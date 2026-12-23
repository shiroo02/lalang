-- ============================================================================
-- Lalang — 012: admin boleh menghapus foto milik akun yang SUDAH dihapus
-- Aplikasi memanggil Storage API dengan login admin setelah admin_delete_user.
-- Foto akun yang masih ada (pemiliknya masih punya profil) tetap tidak bisa
-- dihapus admin lewat jalur ini. Aman dijalankan ulang.
-- ============================================================================

drop policy if exists "lalang admin hapus foto akun terhapus" on storage.objects;

create policy "lalang admin hapus foto akun terhapus" on storage.objects
  for delete to authenticated
  using (
    bucket_id in ('lapak-photos', 'news-photos')
    and public.is_admin()
    and not exists (
      select 1 from public.profiles p
      where p.id::text = (storage.foldername(objects.name))[1]
    )
  );
