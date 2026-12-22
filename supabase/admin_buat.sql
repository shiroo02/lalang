-- ============================================================================
-- Membuat akun ADMIN (jalankan sendiri di SQL Editor — tidak bisa dari aplikasi)
--   1. Daftar akun biasa lewat aplikasi (atau Authentication → Users → Add user)
--      memakai email admin yang kamu inginkan.
--   2. Ganti EMAIL_ADMIN di bawah, lalu jalankan.
-- ============================================================================
update public.profiles
   set role = 'admin'
 where email = 'EMAIL_ADMIN@contoh.com';

-- Pastikan berhasil (harus 1 baris dengan role = admin):
select id, email, role, status from public.profiles where role = 'admin';
