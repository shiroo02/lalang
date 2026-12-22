-- ============================================================================
-- Lalang — 006: data awal (kategori & informasi)
-- Aman dijalankan ulang (tidak menggandakan data).
-- ============================================================================

insert into public.categories (name, grp, sort_order) values
  ('Sembako',            'toko', 1),
  ('Kopi',               'umkm', 2),
  ('Laundry',            'jasa', 3),
  ('Jajanan Sehat',      'umkm', 4),
  ('Sol Sepatu',         'jasa', 5),
  ('Servis Elektronik',  'jasa', 6),
  ('Warung Makan',       'umkm', 7),
  ('Salon & Barbershop', 'jasa', 8)
on conflict do nothing;

insert into public.info_items (title, kind, audience, body, published, published_at)
select * from (values
  ('Panduan Menjadi Mitra', 'panduan', 'mitra',
   E'1. Lengkapi data usaha dan titik lokasi.\n2. Unggah foto tempat usaha yang jelas.\n3. Ajukan verifikasi dan tunggu hasil peninjauan admin.',
   false, null::timestamptz),
  ('Tips Foto Usaha', 'artikel', 'mitra',
   'Gunakan cahaya alami, tampilkan produk dari dekat, dan hindari foto yang buram.',
   false, null::timestamptz),
  ('Kebijakan Privasi', 'kebijakan', 'semua',
   'Ringkasan cara Lalang mengumpulkan dan melindungi data kamu.',
   true, now()),
  ('Pusat Bantuan', 'bantuan', 'semua',
   'Pertanyaan umum dan kontak admin Lalang.',
   true, now())
) as v(title, kind, audience, body, published, published_at)
where not exists (select 1 from public.info_items);
