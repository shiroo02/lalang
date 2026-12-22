-- ============================================================================
-- Lalang — 003: fungsi, trigger, view, dan RPC
-- ============================================================================

-- ------------------------------------------------------------ pembantu ----
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'admin' and p.status = 'active'
  );
$$;

create or replace function public.is_active()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles p where p.id = auth.uid() and p.status = 'active'
  );
$$;

create or replace function public.is_mitra()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles p
    where p.id = auth.uid() and p.role = 'mitra' and p.status = 'active'
  );
$$;

-- Jarak Haversine (meter) — padanan calculateHaversineDistance di Dart.
create or replace function public.haversine_m(
  lat1 double precision, lon1 double precision,
  lat2 double precision, lon2 double precision
) returns double precision language sql immutable parallel safe as $$
  select 2 * 6371000.0 * asin(sqrt(least(1.0,
    power(sin(radians(lat2 - lat1) / 2), 2) +
    cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lon2 - lon1) / 2), 2)
  )));
$$;

-- Catatan aktivitas admin (hanya dipanggil dari fungsi admin di bawah).
create or replace function public.admin_log(p_text text)
returns void language sql security definer set search_path = public as $$
  insert into public.admin_activity (admin_id, text) values (auth.uid(), p_text);
$$;

-- --------------------------------------------------------------- trigger ----
create or replace function public.touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

create trigger lapak_touch before update on public.lapak
  for each row execute function public.touch_updated_at();
create trigger info_touch before update on public.info_items
  for each row execute function public.touch_updated_at();

-- Profil dibuat otomatis saat akun dibuat. Peran HANYA bisa 'customer' atau
-- 'mitra' dari pendaftaran — 'admin' tidak pernah bisa dipilih dari aplikasi.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_role text;
  v_name text;
  v_wa   text;
begin
  v_role := case when new.raw_user_meta_data ->> 'role' = 'mitra' then 'mitra' else 'customer' end;
  v_name := coalesce(nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''), split_part(new.email, '@', 1));
  v_wa   := nullif(regexp_replace(coalesce(new.raw_user_meta_data ->> 'whatsapp', ''), '[^0-9]', '', 'g'), '');

  insert into public.profiles (id, role, full_name, email, whatsapp)
  values (new.id, v_role, v_name, new.email, v_wa);
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Maksimal 3 lapak per akun.
create or replace function public.enforce_lapak_limit()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if (select count(*) from public.lapak where owner_id = new.owner_id) >= 3 then
    raise exception 'Maksimal 3 lapak per akun';
  end if;
  return new;
end $$;
create trigger lapak_limit before insert on public.lapak
  for each row execute function public.enforce_lapak_limit();

-- Maksimal 5 foto per lapak dan per kabar.
create or replace function public.enforce_photo_limit()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_table_name = 'lapak_photos' then
    if (select count(*) from public.lapak_photos where lapak_id = new.lapak_id) >= 5 then
      raise exception 'Maksimal 5 foto per lapak';
    end if;
  else
    if (select count(*) from public.news_photos where news_id = new.news_id) >= 5 then
      raise exception 'Maksimal 5 foto per kabar';
    end if;
  end if;
  return new;
end $$;
create trigger lapak_photos_limit before insert on public.lapak_photos
  for each row execute function public.enforce_photo_limit();
create trigger news_photos_limit before insert on public.news_photos
  for each row execute function public.enforce_photo_limit();

-- Nama penulis ulasan selalu diambil dari profil (tidak bisa dipalsukan).
create or replace function public.set_review_author()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  select coalesce(nullif(split_part(btrim(full_name), ' ', 1), ''), 'Pengguna')
    into new.author_name
  from public.profiles where id = new.user_id;
  new.author_name := coalesce(new.author_name, 'Pengguna');
  return new;
end $$;
create trigger reviews_author before insert on public.reviews
  for each row execute function public.set_review_author();

-- Kabar baru → notifikasi untuk pelanggan yang menyimpan lapak
-- dan tidak membisukannya.
create or replace function public.notify_news_published()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_name text;
begin
  select name into v_name from public.lapak where id = new.lapak_id;

  insert into public.notifications (user_id, kind, title, body, lapak_id, news_id)
  select f.user_id, 'news', new.title, v_name || ' baru mengabarkan: ' || new.body,
         new.lapak_id, new.id
  from public.favorites f
  join public.profiles p on p.id = f.user_id and p.status = 'active'
  where f.lapak_id = new.lapak_id
    and not exists (
      select 1 from public.news_mutes m
      where m.user_id = f.user_id and m.lapak_id = f.lapak_id
    );
  return new;
end $$;
create trigger news_notify after insert on public.lapak_news
  for each row execute function public.notify_news_published();

-- ------------------------------------------------------------ rating ----
-- Rata-rata biasa + skor yang disesuaikan (Bayesian, 5 ulasan semu) agar lapak
-- dengan 1 ulasan bintang 5 tidak otomatis mengalahkan lapak dengan banyak
-- ulasan. Ulasan yang disembunyikan tidak dihitung.
create or replace view public.lapak_ratings with (security_invoker = true) as
with g as (
  select coalesce(avg(rating), 4.0)::numeric as mean
  from public.reviews where not hidden
)
select
  l.id as lapak_id,
  count(r.id)::integer as review_count,
  coalesce(round(avg(r.rating)::numeric, 2), 0) as avg_rating,
  round(((5 * (select mean from g)) + coalesce(sum(r.rating), 0)) / (5 + count(r.id)), 2) as rating_score
from public.lapak l
left join public.reviews r on r.lapak_id = l.id and not r.hidden
group by l.id;

-- ---------------------------------------------------- pencarian terdekat ----
-- Radius maksimal 10 km; tamu (belum login) dibatasi 1 km di SERVER.
create or replace function public.nearby_lapak(
  p_lat double precision,
  p_lon double precision,
  p_radius_m integer,
  p_group text default null,
  p_category uuid default null,
  p_only_open boolean default false
)
returns table (
  id uuid, name text, category_id uuid, category_name text, grp text, type text,
  description text, whatsapp text, price_min integer, price_max integer, address text,
  lat double precision, lon double precision, is_open boolean,
  distance_m double precision, review_count integer, avg_rating numeric,
  rating_score numeric, cover_path text, approved_at timestamptz
)
language sql stable security invoker set search_path = public, extensions as $$
  with q as (
    select least(greatest(p_radius_m, 50),
                 case when auth.uid() is null then 1000 else 10000 end)::double precision as radius
  ),
  base as (
    select l.id, l.name, l.category_id, c.name as category_name, c.grp, l.type,
           l.description, l.whatsapp, l.price_min, l.price_max, l.address,
           l.lat, l.lon, l.is_open,
           public.haversine_m(p_lat, p_lon, l.lat, l.lon) as distance_m,
           coalesce(r.review_count, 0) as review_count,
           coalesce(r.avg_rating, 0) as avg_rating,
           coalesce(r.rating_score, 0) as rating_score,
           (select ph.path from public.lapak_photos ph
             where ph.lapak_id = l.id order by ph.position limit 1) as cover_path,
           l.approved_at
    from public.lapak l
    cross join q
    left join public.categories c on c.id = l.category_id
    left join public.lapak_ratings r on r.lapak_id = l.id
    where l.status = 'approved'
      and extensions.st_dwithin(
            l.location,
            extensions.st_setsrid(extensions.st_makepoint(p_lon, p_lat), 4326)::extensions.geography,
            q.radius * 1.02)
      and (p_group is null or c.grp = p_group)
      and (p_category is null or l.category_id = p_category)
      and (not p_only_open or l.is_open)
  )
  select b.id, b.name, b.category_id, b.category_name, b.grp, b.type,
         b.description, b.whatsapp, b.price_min, b.price_max, b.address,
         b.lat, b.lon, b.is_open, b.distance_m, b.review_count, b.avg_rating,
         b.rating_score, b.cover_path, b.approved_at
  from base b cross join q
  where b.distance_m <= q.radius
  order by b.distance_m;
$$;

-- ------------------------------------------------------------ RPC Mitra ----
-- Buka/tutup lapak: hanya lapak yang sudah disetujui; membuka satu lapak
-- otomatis menutup lapak lain milik akun yang sama.
create or replace function public.set_lapak_open(p_lapak uuid, p_open boolean)
returns void language plpgsql security definer set search_path = public as $$
declare
  v public.lapak%rowtype;
begin
  select * into v from public.lapak where id = p_lapak for update;
  if not found or v.owner_id <> auth.uid() then
    raise exception 'Lapak tidak ditemukan';
  end if;
  if not public.is_active() then
    raise exception 'Akun sedang dibatasi';
  end if;
  if p_open then
    if v.status <> 'approved' then
      raise exception 'Lapak belum disetujui admin';
    end if;
    update public.lapak set is_open = false
      where owner_id = v.owner_id and id <> p_lapak and is_open;
  end if;
  update public.lapak set is_open = p_open where id = p_lapak;
end $$;

-- Live GPS lapak keliling (dipanggil tiap 2–3 menit saat lapak buka).
create or replace function public.update_live_location(
  p_lapak uuid, p_lat double precision, p_lon double precision
) returns void language plpgsql security definer set search_path = public as $$
begin
  if p_lat not between -90 and 90 or p_lon not between -180 and 180 then
    raise exception 'Koordinat tidak valid';
  end if;
  update public.lapak
     set lat = p_lat, lon = p_lon, location_updated_at = now()
   where id = p_lapak and owner_id = auth.uid()
     and type = 'roaming' and is_open and public.is_active();
  if not found then
    raise exception 'Lapak keliling yang sedang buka tidak ditemukan';
  end if;
end $$;

-- Ajukan ulang lapak yang ditolak setelah diperbaiki.
create or replace function public.resubmit_lapak(p_lapak uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  update public.lapak
     set status = 'pending', decision_note = null,
         decided_by = null, decided_at = null
   where id = p_lapak and owner_id = auth.uid()
     and status = 'rejected' and public.is_active();
  if not found then
    raise exception 'Lapak tidak bisa diajukan ulang';
  end if;
end $$;

-- Catat dilihat / klik rute / klik WhatsApp (boleh dipanggil tamu).
create or replace function public.track_lapak_event(p_lapak uuid, p_kind text)
returns void language plpgsql security definer set search_path = public as $$
declare
  d date := (now() at time zone 'Asia/Makassar')::date;
begin
  if p_kind not in ('view', 'route', 'wa') then
    raise exception 'Jenis kejadian tidak valid';
  end if;
  if not exists (select 1 from public.lapak where id = p_lapak and status = 'approved') then
    return;
  end if;
  insert into public.lapak_daily_stats as s (lapak_id, day, views, route_clicks, wa_clicks)
  values (p_lapak, d, (p_kind = 'view')::int, (p_kind = 'route')::int, (p_kind = 'wa')::int)
  on conflict (lapak_id, day) do update set
    views        = s.views + excluded.views,
    route_clicks = s.route_clicks + excluded.route_clicks,
    wa_clicks    = s.wa_clicks + excluded.wa_clicks;
end $$;

-- ------------------------------------------------------------ RPC Admin ----
create or replace function public.admin_decide_lapak(
  p_lapak uuid, p_approve boolean, p_note text default null
) returns void language plpgsql security definer set search_path = public as $$
declare
  v public.lapak%rowtype;
begin
  if not public.is_admin() then
    raise exception 'Akses ditolak' using errcode = '42501';
  end if;
  select * into v from public.lapak where id = p_lapak for update;
  if not found then raise exception 'Pengajuan tidak ditemukan'; end if;
  if v.status <> 'pending' then raise exception 'Pengajuan sudah diputuskan'; end if;
  if not p_approve and coalesce(btrim(p_note), '') = '' then
    raise exception 'Alasan penolakan wajib diisi';
  end if;

  update public.lapak set
    status        = case when p_approve then 'approved' else 'rejected' end,
    decision_note = nullif(btrim(p_note), ''),
    decided_by    = auth.uid(),
    decided_at    = now(),
    approved_at   = case when p_approve then now() else null end
  where id = p_lapak;

  perform public.admin_log(
    case when p_approve then 'Lapak ' || v.name || ' disetujui.'
         else 'Pengajuan ' || v.name || ' ditolak.' end);
end $$;

create or replace function public.admin_resolve_report(
  p_report uuid, p_hide boolean, p_note text default null
) returns void language plpgsql security definer set search_path = public as $$
declare
  r public.reports%rowtype;
begin
  if not public.is_admin() then
    raise exception 'Akses ditolak' using errcode = '42501';
  end if;
  select * into r from public.reports where id = p_report for update;
  if not found then raise exception 'Laporan tidak ditemukan'; end if;
  if r.status <> 'open' then raise exception 'Laporan sudah diputuskan'; end if;
  if p_hide and coalesce(btrim(p_note), '') = '' then
    raise exception 'Alasan wajib diisi jika konten disembunyikan';
  end if;

  update public.reports set
    status        = case when p_hide then 'hidden' else 'kept' end,
    decision_note = nullif(btrim(p_note), ''),
    decided_by    = auth.uid(),
    decided_at    = now()
  where id = p_report;

  if p_hide then
    if r.kind = 'news' then
      update public.lapak_news set hidden = true, hidden_reason = btrim(p_note)
        where id = r.news_id;
      delete from public.notifications where news_id = r.news_id;
    else
      update public.reviews set hidden = true, hidden_reason = btrim(p_note)
        where id = r.review_id;
    end if;
  end if;

  perform public.admin_log(
    case when p_hide then 'Laporan RP-' || lpad(r.seq::text, 3, '0') || ': konten disembunyikan.'
         else 'Laporan RP-' || lpad(r.seq::text, 3, '0') || ' ditinjau, konten dipertahankan.' end);
end $$;

create or replace function public.admin_set_restricted(
  p_user uuid, p_restricted boolean, p_reason text default null
) returns void language plpgsql security definer set search_path = public as $$
declare
  v public.profiles%rowtype;
begin
  if not public.is_admin() then
    raise exception 'Akses ditolak' using errcode = '42501';
  end if;
  if p_user = auth.uid() then raise exception 'Tidak bisa membatasi akun sendiri'; end if;
  select * into v from public.profiles where id = p_user;
  if not found then raise exception 'Akun tidak ditemukan'; end if;
  if v.role = 'admin' then raise exception 'Akun admin tidak bisa dibatasi dari aplikasi'; end if;
  if p_restricted and coalesce(btrim(p_reason), '') = '' then
    raise exception 'Alasan pembatasan wajib diisi';
  end if;

  update public.profiles set
    status = case when p_restricted then 'restricted' else 'active' end,
    restriction_reason = case when p_restricted then btrim(p_reason) else null end
  where id = p_user;

  -- Akun yang dibatasi: semua lapaknya ditutup.
  if p_restricted then
    update public.lapak set is_open = false where owner_id = p_user and is_open;
  end if;

  perform public.admin_log(
    case when p_restricted then 'Akun ' || v.full_name || ' dibatasi.'
         else 'Akses akun ' || v.full_name || ' dipulihkan.' end);
end $$;

-- Hapus akun PERMANEN (beserta lapak, favorit, notifikasi). Ulasan & laporan
-- milik akun tetap ada tanpa identitas. Fungsi ini harus dibuat oleh role
-- `postgres` (SQL Editor) agar boleh menghapus dari auth.users.
-- Catatan: berkas foto di Storage tidak ikut terhapus otomatis.
create or replace function public.admin_delete_user(p_user uuid, p_reason text)
returns void language plpgsql security definer set search_path = public as $$
declare
  v public.profiles%rowtype;
begin
  if not public.is_admin() then
    raise exception 'Akses ditolak' using errcode = '42501';
  end if;
  if p_user = auth.uid() then raise exception 'Tidak bisa menghapus akun sendiri'; end if;
  select * into v from public.profiles where id = p_user;
  if not found then raise exception 'Akun tidak ditemukan'; end if;
  if v.role = 'admin' then raise exception 'Akun admin tidak bisa dihapus dari aplikasi'; end if;
  if char_length(btrim(coalesce(p_reason, ''))) < 5 then
    raise exception 'Alasan penghapusan wajib diisi (minimal 5 huruf)';
  end if;

  perform public.admin_log(
    'Akun ' || v.full_name || ' (' || v.role || ') dihapus permanen. Alasan: ' || btrim(p_reason));

  delete from auth.users where id = p_user;
end $$;

create or replace function public.admin_dashboard()
returns jsonb language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then
    raise exception 'Akses ditolak' using errcode = '42501';
  end if;
  return jsonb_build_object(
    'customers',          (select count(*) from public.profiles where role = 'customer'),
    'mitra',              (select count(*) from public.profiles where role = 'mitra'),
    'restricted',         (select count(*) from public.profiles where status = 'restricted' and role <> 'admin'),
    'lapak_total',        (select count(*) from public.lapak),
    'lapak_approved',     (select count(*) from public.lapak where status = 'approved'),
    'lapak_rejected',     (select count(*) from public.lapak where status = 'rejected'),
    'lapak_pending',      (select count(*) from public.lapak where status = 'pending'),
    'reports_open',       (select count(*) from public.reports where status = 'open'),
    'reports_open_news',  (select count(*) from public.reports where status = 'open' and kind = 'news'),
    'reports_open_review',(select count(*) from public.reports where status = 'open' and kind = 'review'),
    'info_draft',         (select count(*) from public.info_items where not published),
    'info_published',     (select count(*) from public.info_items where published),
    'categories_active',  (select count(*) from public.categories where active)
  );
end $$;

-- Tren harian (zona waktu WITA). p_metric: submitted | approved | rejected |
-- new_users | reports. Hanya admin yang mendapat data (non-admin: kosong).
create or replace function public.admin_trend(p_metric text, p_from date, p_to date)
returns table (day date, value integer)
language sql stable security definer set search_path = public as $$
  select d.d, coalesce(c.n, 0)::integer
  from (
    select g.d0::date as d
    from generate_series(p_from, least(p_to, p_from + 400), interval '1 day') as g(d0)
  ) d
  left join (
    select (e.ts at time zone 'Asia/Makassar')::date as dd, count(*) as n
    from (
      select created_at as ts from public.lapak where p_metric = 'submitted'
      union all
      select decided_at from public.lapak
        where p_metric = 'approved' and status = 'approved' and decided_at is not null
      union all
      select decided_at from public.lapak
        where p_metric = 'rejected' and status = 'rejected' and decided_at is not null
      union all
      select created_at from public.profiles
        where p_metric = 'new_users' and role in ('customer', 'mitra')
      union all
      select created_at from public.reports where p_metric = 'reports'
    ) e
    group by 1
  ) c on c.dd = d.d
  where public.is_admin()
  order by d.d;
$$;
