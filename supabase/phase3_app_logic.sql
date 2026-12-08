-- IM Mart Phase 3 policies and consistency checks.
-- Run once in Supabase SQL Editor. It is safe to run again.

alter table public.products enable row level security;
alter table public.product_images enable row level security;
alter table public.favorites enable row level security;
alter table public.profiles enable row level security;
alter table public.product_reports enable row level security;

-- Marketplace reads.
drop policy if exists "Authenticated users can read products" on public.products;
create policy "Authenticated users can read products"
on public.products for select to authenticated using (true);

drop policy if exists "Authenticated users can read product images" on public.product_images;
create policy "Authenticated users can read product images"
on public.product_images for select to authenticated using (true);

-- Owners manage their own product rows.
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

-- Product image metadata follows ownership of the parent product.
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

-- Prevent duplicate saved items.
create unique index if not exists favorites_user_product_unique
on public.favorites(user_id, product_id);

-- Profiles are readable for seller contact and editable only by owner.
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
