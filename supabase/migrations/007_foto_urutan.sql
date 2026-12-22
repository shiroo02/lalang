-- ============================================================================
-- Lalang — 007: Mitra boleh mengubah URUTAN foto lapak miliknya
-- (hanya kolom `position`). Jalankan setelah 001–006.
-- ============================================================================

grant update (position) on public.lapak_photos to authenticated;

create policy photos_update on public.lapak_photos for update to authenticated
  using (exists (select 1 from public.lapak l
                 where l.id = lapak_photos.lapak_id and l.owner_id = auth.uid()))
  with check (exists (select 1 from public.lapak l
                      where l.id = lapak_photos.lapak_id and l.owner_id = auth.uid()));
