-- IM Mart Phase 5: verified-email + administrator approval workflow.
-- Run this ONCE in Supabase Dashboard > SQL Editor after the Phase 4 migration.
--
-- Workflow:
-- 1. Student registers in Supabase Auth.
-- 2. Student verifies the college email.
-- 3. The verified account appears in the admin app as PENDING.
-- 4. An approved administrator accepts or rejects the registration.
-- 5. Only APPROVED accounts may use marketplace data and storage operations.

begin;

-- ---------------------------------------------------------------------------
-- 1. Registration-review fields
-- ---------------------------------------------------------------------------

alter table public.profiles
  add column if not exists approval_status text,
  add column if not exists email_verified boolean,
  add column if not exists email_verified_at timestamptz,
  add column if not exists approved_at timestamptz,
  add column if not exists approved_by uuid,
  add column if not exists rejected_at timestamptz,
  add column if not exists rejected_by uuid,
  add column if not exists rejection_reason text;

-- Preserve access for accounts that existed before this migration.
-- New accounts created after the trigger update below start as pending.
update public.profiles
set
  approval_status = coalesce(approval_status, 'approved'),
  email_verified = coalesce(email_verified, true),
  email_verified_at = coalesce(email_verified_at, created_at, now()),
  approved_at = case
    when coalesce(approval_status, 'approved') = 'approved'
      then coalesce(approved_at, updated_at, created_at, now())
    else approved_at
  end,
  role = coalesce(nullif(role, ''), 'student');

alter table public.profiles
  alter column approval_status set default 'pending',
  alter column approval_status set not null,
  alter column email_verified set default false,
  alter column email_verified set not null;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'profiles_approval_status_check'
  ) then
    alter table public.profiles
      add constraint profiles_approval_status_check
      check (approval_status in ('pending', 'approved', 'rejected'));
  end if;
end $$;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'profiles_approved_by_fkey'
  ) then
    alter table public.profiles
      add constraint profiles_approved_by_fkey
      foreign key (approved_by) references public.profiles(id) on delete set null;
  end if;

  if not exists (
    select 1
    from pg_constraint
    where conname = 'profiles_rejected_by_fkey'
  ) then
    alter table public.profiles
      add constraint profiles_rejected_by_fkey
      foreign key (rejected_by) references public.profiles(id) on delete set null;
  end if;
end $$;

create index if not exists profiles_approval_status_idx
  on public.profiles(approval_status);

create index if not exists profiles_role_approval_idx
  on public.profiles(role, approval_status);

create index if not exists profiles_email_verified_idx
  on public.profiles(email_verified);

-- ---------------------------------------------------------------------------
-- 2. Auth triggers
-- ---------------------------------------------------------------------------

-- Student-controlled metadata must never be allowed to create an admin role.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  generated_student_id text;
begin
  generated_student_id := split_part(lower(new.email), '@', 1);

  insert into public.profiles (
    id,
    full_name,
    username,
    email,
    student_id,
    phone_number,
    role,
    approval_status,
    email_verified,
    email_verified_at
  ) values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(
      nullif(new.raw_user_meta_data ->> 'username', ''),
      generated_student_id
    ),
    lower(new.email),
    coalesce(
      nullif(new.raw_user_meta_data ->> 'student_id', ''),
      generated_student_id
    ),
    nullif(new.raw_user_meta_data ->> 'phone_number', ''),
    'student',
    'pending',
    new.email_confirmed_at is not null,
    new.email_confirmed_at
  )
  on conflict (id) do update set
    full_name = excluded.full_name,
    username = excluded.username,
    email = excluded.email,
    student_id = excluded.student_id,
    phone_number = coalesce(
      excluded.phone_number,
      public.profiles.phone_number
    ),
    email_verified = excluded.email_verified,
    email_verified_at = excluded.email_verified_at;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- Mirror Supabase email verification into the public profile used by the admin app.
create or replace function public.sync_user_email_verification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.profiles
  set
    email_verified = new.email_confirmed_at is not null,
    email_verified_at = new.email_confirmed_at,
    updated_at = now()
  where id = new.id;

  return new;
end;
$$;

drop trigger if exists on_auth_user_email_confirmed on auth.users;
create trigger on_auth_user_email_confirmed
  after update of email_confirmed_at on auth.users
  for each row
  when (old.email_confirmed_at is distinct from new.email_confirmed_at)
  execute procedure public.sync_user_email_verification();

-- Synchronise verification for existing Auth users where possible.
update public.profiles p
set
  email_verified = au.email_confirmed_at is not null,
  email_verified_at = au.email_confirmed_at
from auth.users au
where p.id = au.id;

-- Existing approved users remain approved even if a legacy Auth row has no
-- confirmation timestamp. New users still follow the verified-email workflow.
update public.profiles
set email_verified = true
where approval_status = 'approved';

-- ---------------------------------------------------------------------------
-- 3. Security helper functions
-- ---------------------------------------------------------------------------

create or replace function public.current_user_is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = (select auth.uid())
      and p.role = 'admin'
      and p.approval_status = 'approved'
  );
$$;

create or replace function public.current_user_is_approved()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = (select auth.uid())
      and p.approval_status = 'approved'
  );
$$;

revoke all on function public.current_user_is_admin() from public;
revoke all on function public.current_user_is_approved() from public;
grant execute on function public.current_user_is_admin() to authenticated;
grant execute on function public.current_user_is_approved() to authenticated;

-- ---------------------------------------------------------------------------
-- 4. Admin-only review RPCs
-- ---------------------------------------------------------------------------

create or replace function public.admin_approve_student(target_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.current_user_is_admin() then
    raise exception 'Administrator access is required.'
      using errcode = '42501';
  end if;

  update public.profiles
  set
    approval_status = 'approved',
    approved_at = now(),
    approved_by = (select auth.uid()),
    rejected_at = null,
    rejected_by = null,
    rejection_reason = null,
    updated_at = now()
  where id = target_user_id
    and role = 'student'
    and email_verified = true;

  if not found then
    raise exception 'The student account was not found or its email is not verified.';
  end if;
end;
$$;

create or replace function public.admin_reject_student(
  target_user_id uuid,
  reason text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.current_user_is_admin() then
    raise exception 'Administrator access is required.'
      using errcode = '42501';
  end if;

  update public.profiles
  set
    approval_status = 'rejected',
    rejected_at = now(),
    rejected_by = (select auth.uid()),
    rejection_reason = nullif(trim(reason), ''),
    approved_at = null,
    approved_by = null,
    updated_at = now()
  where id = target_user_id
    and role = 'student';

  if not found then
    raise exception 'The student account was not found.';
  end if;
end;
$$;

create or replace function public.admin_return_student_to_pending(
  target_user_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.current_user_is_admin() then
    raise exception 'Administrator access is required.'
      using errcode = '42501';
  end if;

  update public.profiles
  set
    approval_status = 'pending',
    approved_at = null,
    approved_by = null,
    rejected_at = null,
    rejected_by = null,
    rejection_reason = null,
    updated_at = now()
  where id = target_user_id
    and role = 'student';

  if not found then
    raise exception 'The student account was not found.';
  end if;
end;
$$;

revoke all on function public.admin_approve_student(uuid) from public;
revoke all on function public.admin_reject_student(uuid, text) from public;
revoke all on function public.admin_return_student_to_pending(uuid) from public;
grant execute on function public.admin_approve_student(uuid) to authenticated;
grant execute on function public.admin_reject_student(uuid, text) to authenticated;
grant execute on function public.admin_return_student_to_pending(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 5. Profiles permissions and RLS
-- ---------------------------------------------------------------------------

alter table public.profiles enable row level security;

-- Prevent students from changing role or approval fields through the client.
revoke update on table public.profiles from authenticated;
grant update (
  full_name,
  username,
  phone_number,
  profile_image_url,
  updated_at
) on public.profiles to authenticated;

drop policy if exists "Authenticated users can read profiles" on public.profiles;
drop policy if exists "Users update own profile" on public.profiles;
drop policy if exists "Users read own profile or approved sellers" on public.profiles;
drop policy if exists "Administrators read all profiles" on public.profiles;

create policy "Users read own profile or approved sellers"
on public.profiles
for select
to authenticated
using (
  id = (select auth.uid())
  or public.current_user_is_admin()
  or (
    public.current_user_is_approved()
    and approval_status = 'approved'
  )
);

create policy "Approved users update own editable profile fields"
on public.profiles
for update
to authenticated
using (
  id = (select auth.uid())
  and public.current_user_is_approved()
)
with check (
  id = (select auth.uid())
  and public.current_user_is_approved()
);

-- ---------------------------------------------------------------------------
-- 6. Marketplace RLS: approved users only
-- ---------------------------------------------------------------------------

alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.product_images enable row level security;
alter table public.favorites enable row level security;
alter table public.product_reports enable row level security;

-- Categories
drop policy if exists "Authenticated users can read categories" on public.categories;
drop policy if exists "Approved users can read categories" on public.categories;
create policy "Approved users can read categories"
on public.categories for select to authenticated
using (public.current_user_is_approved());

-- Products
drop policy if exists "Authenticated users can read products" on public.products;
drop policy if exists "Users insert own products" on public.products;
drop policy if exists "Users update own products" on public.products;
drop policy if exists "Users delete own products" on public.products;

create policy "Approved users can read products"
on public.products for select to authenticated
using (public.current_user_is_approved());

create policy "Approved users insert own products"
on public.products for insert to authenticated
with check (
  public.current_user_is_approved()
  and seller_id = (select auth.uid())
);

create policy "Approved users update own products"
on public.products for update to authenticated
using (
  public.current_user_is_approved()
  and seller_id = (select auth.uid())
)
with check (
  public.current_user_is_approved()
  and seller_id = (select auth.uid())
);

create policy "Approved users delete own products"
on public.products for delete to authenticated
using (
  public.current_user_is_approved()
  and seller_id = (select auth.uid())
);

-- Product image metadata
drop policy if exists "Authenticated users can read product images" on public.product_images;
drop policy if exists "Users insert images for own products" on public.product_images;
drop policy if exists "Users delete images for own products" on public.product_images;

create policy "Approved users can read product images"
on public.product_images for select to authenticated
using (public.current_user_is_approved());

create policy "Approved users insert images for own products"
on public.product_images for insert to authenticated
with check (
  public.current_user_is_approved()
  and exists (
    select 1
    from public.products p
    where p.id = product_id
      and p.seller_id = (select auth.uid())
  )
);

create policy "Approved users delete images for own products"
on public.product_images for delete to authenticated
using (
  public.current_user_is_approved()
  and exists (
    select 1
    from public.products p
    where p.id = product_id
      and p.seller_id = (select auth.uid())
  )
);

-- Favorites
drop policy if exists "Users read own favorites" on public.favorites;
drop policy if exists "Users insert own favorites" on public.favorites;
drop policy if exists "Users delete own favorites" on public.favorites;

create policy "Approved users read own favorites"
on public.favorites for select to authenticated
using (
  public.current_user_is_approved()
  and user_id = (select auth.uid())
);

create policy "Approved users insert own favorites"
on public.favorites for insert to authenticated
with check (
  public.current_user_is_approved()
  and user_id = (select auth.uid())
);

create policy "Approved users delete own favorites"
on public.favorites for delete to authenticated
using (
  public.current_user_is_approved()
  and user_id = (select auth.uid())
);

-- Product reports
drop policy if exists "Users submit own reports" on public.product_reports;
drop policy if exists "Administrators read reports" on public.product_reports;
drop policy if exists "Administrators update reports" on public.product_reports;

create policy "Approved users submit own reports"
on public.product_reports for insert to authenticated
with check (
  public.current_user_is_approved()
  and reporter_id = (select auth.uid())
);

create policy "Administrators read reports"
on public.product_reports for select to authenticated
using (public.current_user_is_admin());

create policy "Administrators update reports"
on public.product_reports for update to authenticated
using (public.current_user_is_admin())
with check (public.current_user_is_admin());

-- ---------------------------------------------------------------------------
-- 7. Product-image Storage policies: approved users only
-- ---------------------------------------------------------------------------

-- Existing policy names from earlier phases are removed before replacement.
drop policy if exists "Authenticated users can upload product images" on storage.objects;
drop policy if exists "Authenticated users can update product images" on storage.objects;
drop policy if exists "Authenticated users can delete product images" on storage.objects;
drop policy if exists "Users upload to their own product image folder" on storage.objects;
drop policy if exists "Users update their own product images" on storage.objects;
drop policy if exists "Users delete their own product images" on storage.objects;
drop policy if exists "Users upload product images to own folder" on storage.objects;
drop policy if exists "Users update own product images" on storage.objects;
drop policy if exists "Users delete own product images" on storage.objects;

create policy "Approved users upload product images to own folder"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'product-images'
  and public.current_user_is_approved()
  and (storage.foldername(name))[1] = (select auth.uid()::text)
);

create policy "Approved users update own product images"
on storage.objects for update to authenticated
using (
  bucket_id = 'product-images'
  and public.current_user_is_approved()
  and (storage.foldername(name))[1] = (select auth.uid()::text)
)
with check (
  bucket_id = 'product-images'
  and public.current_user_is_approved()
  and (storage.foldername(name))[1] = (select auth.uid()::text)
);

create policy "Approved users delete own product images"
on storage.objects for delete to authenticated
using (
  bucket_id = 'product-images'
  and public.current_user_is_approved()
  and (storage.foldername(name))[1] = (select auth.uid()::text)
);

commit;

-- ---------------------------------------------------------------------------
-- 8. ONE-TIME ADMIN SETUP (run separately after this migration)
-- ---------------------------------------------------------------------------
-- First create/verify an account in Supabase Authentication, then replace the
-- email below and run the UPDATE manually in SQL Editor:
--
-- update public.profiles
-- set
--   role = 'admin',
--   approval_status = 'approved',
--   email_verified = true,
--   approved_at = coalesce(approved_at, now()),
--   updated_at = now()
-- where lower(email) = lower('YOUR_ADMIN_EMAIL');
--
-- Never place a service_role/secret key inside either Flutter application.
