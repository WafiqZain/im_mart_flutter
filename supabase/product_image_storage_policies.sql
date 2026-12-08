-- Run this once in Supabase SQL Editor.
-- It matches the existing public Storage bucket name exactly: PRODUCT-IMAGES
-- Flutter uploads to: <auth.uid()>/<product_id>/<filename>

create policy "Authenticated users can view product images"
on storage.objects for select
to authenticated
using (bucket_id = 'PRODUCT-IMAGES');

create policy "Users upload product images to own folder"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'PRODUCT-IMAGES'
  and (storage.foldername(name))[1] = (select auth.uid()::text)
);

create policy "Users update own product images"
on storage.objects for update
to authenticated
using (
  bucket_id = 'PRODUCT-IMAGES'
  and (storage.foldername(name))[1] = (select auth.uid()::text)
)
with check (
  bucket_id = 'PRODUCT-IMAGES'
  and (storage.foldername(name))[1] = (select auth.uid()::text)
);

create policy "Users delete own product images"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'PRODUCT-IMAGES'
  and (storage.foldername(name))[1] = (select auth.uid()::text)
);
