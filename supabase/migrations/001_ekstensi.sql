-- ============================================================================
-- Lalang — 001: ekstensi
-- Jalankan di Supabase → SQL Editor, urut dari 001 sampai 006.
-- ============================================================================

-- PostGIS: pencarian "terdekat" (ST_DWithin) dan indeks lokasi.
create extension if not exists postgis with schema extensions;
