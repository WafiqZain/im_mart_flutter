-- IM Mart Phase 4: authentication metadata, marketplace, favorites and RLS.
-- Run in Supabase Dashboard > SQL Editor after phase3_app_logic.sql.

-- Required product columns used by the Flutter application.
alter table public.products
  add column if not exists marketplace_type text,
  add column if not exists seller_display_name text;

-- Keep marketplace values predictable.
do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'products_marketplace_type_check'
  ) then
    alter table public.products
      add constraint products_marketplace_type_check
      check (marketplace_type in ('CSR', 'ETR', 'OTHERS'));
  end if;
end $$;

-- Rebuild the new-user trigger so student_id and username are generated from
-- the part before @ when users register with their college email.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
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
    role
  ) values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(nullif(new.raw_user_meta_data ->> 'username', ''), generated_student_id),
    lower(new.email),
    coalesce(nullif(new.raw_user_meta_data ->> 'student_id', ''), generated_student_id),
    nullif(new.raw_user_meta_data ->> 'phone_number', ''),
    coalesce(nullif(new.raw_user_meta_data ->> 'role', ''), 'student')
  )
  on conflict (id) do update set
    full_name = excluded.full_name,
    username = excluded.username,
    email = excluded.email,
    student_id = excluded.student_id,
    phone_number = coalesce(excluded.phone_number, public.profiles.phone_number);

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- Repair missing student IDs for existing profiles.
update public.profiles
set
  student_id = split_part(lower(email), '@', 1),
  username = coalesce(nullif(username, ''), split_part(lower(email), '@', 1))
where email like '%@inderamahkota.kpm.edu.my'
  and (student_id is null or student_id = '' or username is null or username = '');

-- Prevent duplicate favorites.
create unique index if not exists favorites_user_product_unique
on public.favorites(user_id, product_id);

-- Enable RLS.
alter table public.products enable row level security;
alter table public.product_images enable row level security;
alter table public.favorites enable row level security;
alter table public.profiles enable row level security;
alter table public.product_reports enable row level security;

-- Products.
drop policy if exists "Authenticated users can read products" on public.products;
create policy "Authenticated users can read products"
on public.products for select to authenticated using (true);

drop policy if exists "Users insert own products" on public.products;
create policy "Users insert own products"
on public.products for insert to authenticated
with check (seller_id = auth.uid());

drop policy if exists "Users update own products" on public.products;
create policy "Users update own products"
on public.products for update to authenticated
using (seller_id = auth.uid()) with check (seller_id = auth.uid());

drop policy if exists "Users delete own products" on public.products;
create policy "Users delete own products"
on public.products for delete to authenticated
using (seller_id = auth.uid());

-- Product images.
drop policy if exists "Authenticated users can read product images" on public.product_images;
create policy "Authenticated users can read product images"
on public.product_images for select to authenticated using (true);

drop policy if exists "Users insert images for own products" on public.product_images;
create policy "Users insert images for own products"
on public.product_images for insert to authenticated
with check (exists (
  select 1 from public.products p
  where p.id = product_id and p.seller_id = auth.uid()
));

drop policy if exists "Users delete images for own products" on public.product_images;
create policy "Users delete images for own products"
on public.product_images for delete to authenticated
using (exists (
  select 1 from public.products p
  where p.id = product_id and p.seller_id = auth.uid()
));

-- Favorites.
drop policy if exists "Users read own favorites" on public.favorites;
create policy "Users read own favorites"
on public.favorites for select to authenticated using (user_id = auth.uid());

drop policy if exists "Users insert own favorites" on public.favorites;
create policy "Users insert own favorites"
on public.favorites for insert to authenticated with check (user_id = auth.uid());

drop policy if exists "Users delete own favorites" on public.favorites;
create policy "Users delete own favorites"
on public.favorites for delete to authenticated using (user_id = auth.uid());

-- Profiles.
drop policy if exists "Authenticated users can read profiles" on public.profiles;
create policy "Authenticated users can read profiles"
on public.profiles for select to authenticated using (true);

drop policy if exists "Users update own profile" on public.profiles;
create policy "Users update own profile"
on public.profiles for update to authenticated
using (id = auth.uid()) with check (id = auth.uid());

-- Reports.
drop policy if exists "Users submit own reports" on public.product_reports;
create policy "Users submit own reports"
on public.product_reports for insert to authenticated
with check (reporter_id = auth.uid());
