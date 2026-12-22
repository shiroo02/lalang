-- ============================================================================
-- Lalang — 004: hak akses & Row Level Security (RLS)
-- Prinsip: aplikasi hanya boleh melakukan apa yang diizinkan di sini.
-- Peran, status akun, status lapak, dan keputusan admin TIDAK bisa diubah
-- langsung dari aplikasi — hanya lewat fungsi (RPC) di 003.
-- ============================================================================

-- Mulai dari nol: cabut semua hak, lalu beri hanya yang diperlukan.
revoke all on all tables    in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
revoke execute on all functions in schema public from public, anon, authenticated;

alter table public.profiles          enable row level security;
alter table public.categories        enable row level security;
alter table public.lapak             enable row level security;
alter table public.lapak_hours       enable row level security;
alter table public.lapak_photos      enable row level security;
alter table public.lapak_news        enable row level security;
alter table public.news_photos       enable row level security;
alter table public.favorites         enable row level security;
alter table public.news_mutes        enable row level security;
alter table public.notifications     enable row level security;
alter table public.reviews           enable row level security;
alter table public.reports           enable row level security;
alter table public.info_items        enable row level security;
alter table public.admin_activity    enable row level security;
alter table public.lapak_daily_stats enable row level security;

-- ---------------------------------------------------------------- profil ----
grant select on public.profiles to authenticated;
-- Hanya kolom ini yang boleh diubah pemilik akun (BUKAN role/status).
grant update (full_name, whatsapp, address, default_lat, default_lon)
  on public.profiles to authenticated;

create policy profiles_select on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_admin());
create policy profiles_update on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- -------------------------------------------------------------- kategori ----
grant select on public.categories to anon, authenticated;
grant insert, update, delete on public.categories to authenticated;

create policy categories_select on public.categories for select to anon, authenticated
  using (active or public.is_admin());
create policy categories_admin on public.categories for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- ----------------------------------------------------------------- lapak ----
grant select on public.lapak to anon, authenticated;
grant insert (owner_id, category_id, name, type, description, whatsapp,
              price_min, price_max, address, lat, lon)
  on public.lapak to authenticated;
grant update (category_id, name, description, whatsapp,
              price_min, price_max, address, lat, lon)
  on public.lapak to authenticated;
grant delete on public.lapak to authenticated;

create policy lapak_select on public.lapak for select to anon, authenticated
  using (status = 'approved' or owner_id = auth.uid() or public.is_admin());
create policy lapak_insert on public.lapak for insert to authenticated
  with check (owner_id = auth.uid() and public.is_mitra());
create policy lapak_update on public.lapak for update to authenticated
  using (owner_id = auth.uid() and public.is_active())
  with check (owner_id = auth.uid());
create policy lapak_delete on public.lapak for delete to authenticated
  using (owner_id = auth.uid());

-- Jam operasional
grant select on public.lapak_hours to anon, authenticated;
grant insert, update, delete on public.lapak_hours to authenticated;

create policy hours_select on public.lapak_hours for select to anon, authenticated
  using (exists (select 1 from public.lapak l where l.id = lapak_hours.lapak_id));
create policy hours_write on public.lapak_hours for all to authenticated
  using (exists (select 1 from public.lapak l
                 where l.id = lapak_hours.lapak_id and l.owner_id = auth.uid()))
  with check (exists (select 1 from public.lapak l
                      where l.id = lapak_hours.lapak_id and l.owner_id = auth.uid()));

-- Foto lapak
grant select on public.lapak_photos to anon, authenticated;
grant insert (lapak_id, path, position), delete on public.lapak_photos to authenticated;

create policy photos_select on public.lapak_photos for select to anon, authenticated
  using (exists (select 1 from public.lapak l where l.id = lapak_photos.lapak_id));
create policy photos_insert on public.lapak_photos for insert to authenticated
  with check (exists (select 1 from public.lapak l
                      where l.id = lapak_photos.lapak_id and l.owner_id = auth.uid()));
create policy photos_delete on public.lapak_photos for delete to authenticated
  using (exists (select 1 from public.lapak l
                 where l.id = lapak_photos.lapak_id and l.owner_id = auth.uid()));

-- ----------------------------------------------------------------- kabar ----
grant select on public.lapak_news to anon, authenticated;
grant insert (lapak_id, title, body) on public.lapak_news to authenticated;
grant delete on public.lapak_news to authenticated;

create policy news_select on public.lapak_news for select to anon, authenticated
  using (
    (not hidden and exists (select 1 from public.lapak l
                            where l.id = lapak_news.lapak_id and l.status = 'approved'))
    or exists (select 1 from public.lapak l
               where l.id = lapak_news.lapak_id and l.owner_id = auth.uid())
    or public.is_admin()
  );
create policy news_insert on public.lapak_news for insert to authenticated
  with check (
    public.is_active()
    and exists (select 1 from public.lapak l
                where l.id = lapak_news.lapak_id and l.owner_id = auth.uid()
                  and l.status = 'approved')
  );
create policy news_delete on public.lapak_news for delete to authenticated
  using (exists (select 1 from public.lapak l
                 where l.id = lapak_news.lapak_id and l.owner_id = auth.uid()));

grant select on public.news_photos to anon, authenticated;
grant insert (news_id, path, position), delete on public.news_photos to authenticated;

create policy newsphotos_select on public.news_photos for select to anon, authenticated
  using (exists (select 1 from public.lapak_news n where n.id = news_photos.news_id));
create policy newsphotos_insert on public.news_photos for insert to authenticated
  with check (exists (select 1 from public.lapak_news n
                      join public.lapak l on l.id = n.lapak_id
                      where n.id = news_photos.news_id and l.owner_id = auth.uid()));
create policy newsphotos_delete on public.news_photos for delete to authenticated
  using (exists (select 1 from public.lapak_news n
                 join public.lapak l on l.id = n.lapak_id
                 where n.id = news_photos.news_id and l.owner_id = auth.uid()));

-- ------------------------------------------- favorit, bisukan, notifikasi ----
grant select, insert, delete on public.favorites to authenticated;
create policy fav_select on public.favorites for select to authenticated
  using (user_id = auth.uid());
create policy fav_insert on public.favorites for insert to authenticated
  with check (user_id = auth.uid() and public.is_active());
create policy fav_delete on public.favorites for delete to authenticated
  using (user_id = auth.uid());

grant select, insert, delete on public.news_mutes to authenticated;
create policy mutes_select on public.news_mutes for select to authenticated
  using (user_id = auth.uid());
create policy mutes_insert on public.news_mutes for insert to authenticated
  with check (user_id = auth.uid() and public.is_active());
create policy mutes_delete on public.news_mutes for delete to authenticated
  using (user_id = auth.uid());

grant select, delete on public.notifications to authenticated;
grant update (read) on public.notifications to authenticated;
create policy notif_select on public.notifications for select to authenticated
  using (user_id = auth.uid());
create policy notif_update on public.notifications for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy notif_delete on public.notifications for delete to authenticated
  using (user_id = auth.uid());

-- ---------------------------------------------------------------- ulasan ----
-- Aturan ulasan yang sah: harus login & akun aktif, lapak sudah disetujui,
-- bukan lapak milik sendiri, dan satu ulasan per lapak (unique di tabel).
grant select on public.reviews to anon, authenticated;
grant insert (lapak_id, user_id, rating, body) on public.reviews to authenticated;
grant delete on public.reviews to authenticated;

create policy reviews_select on public.reviews for select to anon, authenticated
  using (not hidden or user_id = auth.uid() or public.is_admin());
create policy reviews_insert on public.reviews for insert to authenticated
  with check (
    user_id = auth.uid() and public.is_active()
    and exists (select 1 from public.lapak l
                where l.id = reviews.lapak_id and l.status = 'approved'
                  and l.owner_id <> auth.uid())
  );
create policy reviews_delete on public.reviews for delete to authenticated
  using (user_id = auth.uid());

-- --------------------------------------------------------------- laporan ----
grant select on public.reports to authenticated;
grant insert (kind, news_id, review_id, reporter_id, reason, note)
  on public.reports to authenticated;

create policy reports_select on public.reports for select to authenticated
  using (reporter_id = auth.uid() or public.is_admin());
create policy reports_insert on public.reports for insert to authenticated
  with check (reporter_id = auth.uid() and public.is_active());

-- ------------------------------------------------- informasi, aktivitas ----
grant select on public.info_items to anon, authenticated;
grant insert, update, delete on public.info_items to authenticated;
create policy info_select on public.info_items for select to anon, authenticated
  using (published or public.is_admin());
create policy info_admin on public.info_items for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

grant select on public.admin_activity to authenticated;
create policy activity_select on public.admin_activity for select to authenticated
  using (public.is_admin());

-- --------------------------------------------------------------- statistik ----
grant select on public.lapak_daily_stats to authenticated;
create policy stats_select on public.lapak_daily_stats for select to authenticated
  using (public.is_admin()
         or exists (select 1 from public.lapak l
                    where l.id = lapak_daily_stats.lapak_id and l.owner_id = auth.uid()));

grant select on public.lapak_ratings to anon, authenticated;

-- ------------------------------------------------------- hak jalan fungsi ----
-- Boleh dipanggil siapa saja (termasuk tamu):
grant execute on function public.is_admin(), public.is_active(), public.is_mitra() to anon, authenticated;
grant execute on function public.haversine_m(double precision, double precision, double precision, double precision) to anon, authenticated;
grant execute on function public.nearby_lapak(double precision, double precision, integer, text, uuid, boolean) to anon, authenticated;
grant execute on function public.track_lapak_event(uuid, text) to anon, authenticated;

-- Hanya pengguna yang login (fungsi admin memeriksa is_admin() lagi di dalamnya):
grant execute on function public.set_lapak_open(uuid, boolean) to authenticated;
grant execute on function public.update_live_location(uuid, double precision, double precision) to authenticated;
grant execute on function public.resubmit_lapak(uuid) to authenticated;
grant execute on function public.admin_decide_lapak(uuid, boolean, text) to authenticated;
grant execute on function public.admin_resolve_report(uuid, boolean, text) to authenticated;
grant execute on function public.admin_set_restricted(uuid, boolean, text) to authenticated;
grant execute on function public.admin_delete_user(uuid, text) to authenticated;
grant execute on function public.admin_dashboard() to authenticated;
grant execute on function public.admin_trend(text, date, date) to authenticated;
-- admin_log sengaja TIDAK diberi hak: hanya dipakai dari dalam fungsi admin.
