-- ============================================================================
-- Lalang — 005: penyimpanan foto (Storage)
-- Batas 1 MB per berkas ditegakkan di server (sesuai PRD: foto < 1 MB).
-- Folder pertama pada path = id pengguna, mis. "<user-id>/<lapak-id>/1.jpg".
-- ============================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('lapak-photos',   'lapak-photos',   true, 1048576, array['image/jpeg', 'image/png', 'image/webp']),
  ('news-photos',    'news-photos',    true, 1048576, array['image/jpeg', 'image/png', 'image/webp']),
  ('category-icons', 'category-icons', true,  262144, array['image/png', 'image/webp', 'image/svg+xml'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- Semua orang boleh melihat foto (bucket publik).
create policy "lalang foto dilihat semua" on storage.objects
  for select to anon, authenticated
  using (bucket_id in ('lapak-photos', 'news-photos', 'category-icons'));

-- Mitra mengunggah hanya ke folder miliknya.
create policy "lalang unggah ke folder sendiri" on storage.objects
  for insert to authenticated
  with check (
    bucket_id in ('lapak-photos', 'news-photos')
    and (storage.foldername(name))[1] = auth.uid()::text
    and public.is_mitra()
  );

create policy "lalang hapus foto sendiri" on storage.objects
  for delete to authenticated
  using (
    bucket_id in ('lapak-photos', 'news-photos')
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- Ikon kategori: hanya admin.
create policy "lalang ikon kategori admin" on storage.objects
  for all to authenticated
  using (bucket_id = 'category-icons' and public.is_admin())
  with check (bucket_id = 'category-icons' and public.is_admin());
