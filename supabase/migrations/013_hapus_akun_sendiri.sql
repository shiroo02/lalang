-- ============================================================================
-- Lalang — 013: pengguna menghapus akunnya sendiri
-- Jalankan di SQL Editor (role `postgres`) setelah 001–012, karena fungsi ini
-- menghapus dari auth.users. Aman dijalankan ulang.
--
-- Foto di Storage dihapus aplikasi SEBELUM memanggil fungsi ini (izinnya sudah
-- ada di 005: pemilik boleh menghapus foldernya sendiri).
-- ============================================================================

create or replace function public.delete_own_account()
returns void language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v public.profiles%rowtype;
begin
  if v_uid is null then
    raise exception 'Sesi tidak ditemukan. Silakan masuk ulang.' using errcode = '42501';
  end if;
  -- Bukan is_admin(): admin yang dibatasi pun tetap ditolak.
  -- Baris dikunci agar pembatasan oleh admin tidak menyela di tengah jalan.
  select * into v from public.profiles where id = v_uid for update;
  if v.role = 'admin' then
    raise exception 'Akun admin tidak bisa dihapus dari aplikasi' using errcode = '42501';
  end if;
  if v.status = 'restricted' then
    raise exception 'Akunmu sedang dibatasi. Hubungi admin.' using errcode = '42501';
  end if;

  -- Ulasan memakai ON DELETE SET NULL, jadi harus dihapus sendiri.
  delete from public.reviews where user_id = v_uid;
  -- Profil, lapak (jam, foto, kabar, statistik), favorit, bisukan, notifikasi,
  -- dan riwayat pencarian ikut terhapus lewat ON DELETE CASCADE.
  delete from auth.users where id = v_uid;
end $$;

revoke all on function public.delete_own_account() from public, anon, authenticated, service_role;
grant execute on function public.delete_own_account() to authenticated;
