-- IM Mart Phase 2 migration
-- Run this entire file once in Supabase Dashboard -> SQL Editor.

-- 1) Separate the page/marketplace (CSR, ETR, OTHERS) from product category.
alter table public.products
  add column if not exists marketplace_type text;

alter table public.products
  add column if not exists seller_display_name text;

update public.products
set marketplace_type = 'OTHERS'
where marketplace_type is null or trim(marketplace_type) = '';

update public.products
set seller_display_name = 'Unknown seller'
where seller_display_name is null or trim(seller_display_name) = '';

alter table public.products
  alter column marketplace_type set default 'OTHERS';

alter table public.products
  alter column marketplace_type set not null;

alter table public.products
  alter column seller_display_name set not null;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'products_marketplace_type_check'
      and conrelid = 'public.products'::regclass
  ) then
    alter table public.products
      add constraint products_marketplace_type_check
      check (marketplace_type in ('CSR', 'ETR', 'OTHERS'));
  end if;
end $$;

create index if not exists products_marketplace_type_created_at_idx
  on public.products (marketplace_type, created_at desc);

-- 2) Create the exact Storage bucket used by Flutter.
-- Bucket IDs are case-sensitive. The app now consistently uses: product-images
insert into storage.buckets (id, name, public)
values ('product-images', 'product-images', true)
on conflict (id) do update set public = excluded.public;

-- 3) Recreate policies for the new bucket in an idempotent way.
drop policy if exists "Public can view product images" on storage.objects;
drop policy if exists "Users upload product images to own folder" on storage.objects;
drop policy if exists "Users update own product images" on storage.objects;
drop policy if exists "Users delete own product images" on storage.objects;

create policy "Public can view product images"
on storage.objects for select
to public
using (bucket_id = 'product-images');

create policy "Users upload product images to own folder"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'product-images'
  and (storage.foldername(name))[1] = (select auth.uid()::text)
);

create policy "Users update own product images"
on storage.objects for update
to authenticated
using (
  bucket_id = 'product-images'
  and (storage.foldername(name))[1] = (select auth.uid()::text)
)
with check (
  bucket_id = 'product-images'
  and (storage.foldername(name))[1] = (select auth.uid()::text)
);

create policy "Users delete own product images"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'product-images'
  and (storage.foldername(name))[1] = (select auth.uid()::text)
);
