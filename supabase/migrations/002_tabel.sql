-- ============================================================================
-- Lalang — 002: tabel
-- Catatan: peran (role) & status akun hanya bisa diubah oleh admin lewat fungsi
-- khusus (lihat 003) — bukan oleh aplikasi.
-- ============================================================================

-- ---------------------------------------------------------------- profil ----
create table public.profiles (
  id                 uuid primary key references auth.users (id) on delete cascade,
  role               text not null default 'customer'
                       check (role in ('customer', 'mitra', 'admin')),
  status             text not null default 'active'
                       check (status in ('active', 'restricted')),
  full_name          text not null default '',
  email              text,
  whatsapp           text,
  address            text,
  default_lat        double precision check (default_lat between -90 and 90),
  default_lon        double precision check (default_lon between -180 and 180),
  restriction_reason text,
  created_at         timestamptz not null default now()
);

-- -------------------------------------------------------------- kategori ----
create table public.categories (
  id         uuid primary key default gen_random_uuid(),
  name       text not null check (char_length(btrim(name)) between 2 and 40),
  grp        text not null check (grp in ('toko', 'umkm', 'jasa')),
  icon_path  text,                       -- ikon unggahan admin (bucket category-icons)
  active     boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);
create unique index categories_name_lower_uq on public.categories (lower(name));

-- ----------------------------------------------------------------- lapak ----
create table public.lapak (
  id                  uuid primary key default gen_random_uuid(),
  seq                 bigint generated always as identity,   -- untuk kode LP-0001
  owner_id            uuid not null references public.profiles (id) on delete cascade,
  category_id         uuid references public.categories (id) on delete set null,
  name                text not null check (char_length(btrim(name)) between 3 and 80),
  type                text not null check (type in ('fixed', 'roaming')),
  description         text not null default '' check (char_length(description) <= 1000),
  whatsapp            text not null,
  price_min           integer check (price_min >= 0),
  price_max           integer check (price_max >= 0),
  address             text,
  lat                 double precision not null check (lat between -90 and 90),
  lon                 double precision not null check (lon between -180 and 180),
  location            extensions.geography(point, 4326)
                        generated always as (
                          extensions.st_setsrid(extensions.st_makepoint(lon, lat), 4326)::extensions.geography
                        ) stored,
  location_updated_at timestamptz,        -- terakhir lokasi (live GPS) diperbarui
  is_open             boolean not null default false,
  status              text not null default 'pending'
                        check (status in ('pending', 'approved', 'rejected')),
  decision_note       text,
  decided_by          uuid references public.profiles (id) on delete set null,
  decided_at          timestamptz,
  approved_at         timestamptz,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now(),
  constraint lapak_price_order check (price_max is null or price_min is null or price_max >= price_min),
  constraint lapak_open_only_if_approved check (not is_open or status = 'approved')
);
create index lapak_location_gix on public.lapak using gist (location);
create index lapak_owner_idx    on public.lapak (owner_id);
create index lapak_status_idx   on public.lapak (status);
-- Satu akun hanya boleh punya SATU lapak yang buka pada satu waktu.
create unique index lapak_one_open_per_owner on public.lapak (owner_id) where is_open;

-- Jam operasional: day 1 = Senin ... 7 = Minggu
create table public.lapak_hours (
  lapak_id   uuid not null references public.lapak (id) on delete cascade,
  day        smallint not null check (day between 1 and 7),
  active     boolean not null default true,
  open_time  time,
  close_time time,
  primary key (lapak_id, day)
);

create table public.lapak_photos (
  id         uuid primary key default gen_random_uuid(),
  lapak_id   uuid not null references public.lapak (id) on delete cascade,
  path       text not null,               -- path di bucket lapak-photos
  position   smallint not null default 0,
  created_at timestamptz not null default now()
);
create index lapak_photos_lapak_idx on public.lapak_photos (lapak_id, position);

-- ----------------------------------------------------------------- kabar ----
create table public.lapak_news (
  id            uuid primary key default gen_random_uuid(),
  lapak_id      uuid not null references public.lapak (id) on delete cascade,
  title         text not null check (char_length(btrim(title)) between 3 and 80),
  body          text not null check (char_length(btrim(body)) between 3 and 500),
  hidden        boolean not null default false,
  hidden_reason text,
  created_at    timestamptz not null default now()
);
create index lapak_news_lapak_idx on public.lapak_news (lapak_id, created_at desc);

create table public.news_photos (
  id         uuid primary key default gen_random_uuid(),
  news_id    uuid not null references public.lapak_news (id) on delete cascade,
  path       text not null,               -- path di bucket news-photos
  position   smallint not null default 0
);

-- ------------------------------------------- favorit, bisukan, notifikasi ----
create table public.favorites (
  user_id    uuid not null references public.profiles (id) on delete cascade,
  lapak_id   uuid not null references public.lapak (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, lapak_id)
);

create table public.news_mutes (
  user_id    uuid not null references public.profiles (id) on delete cascade,
  lapak_id   uuid not null references public.lapak (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, lapak_id)
);

create table public.notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles (id) on delete cascade,
  kind       text not null check (kind in ('news')),
  title      text not null,
  body       text not null,
  lapak_id   uuid references public.lapak (id) on delete cascade,
  news_id    uuid references public.lapak_news (id) on delete cascade,
  read       boolean not null default false,
  created_at timestamptz not null default now()
);
create index notifications_user_idx on public.notifications (user_id, created_at desc);

-- ---------------------------------------------------------------- ulasan ----
create table public.reviews (
  id            uuid primary key default gen_random_uuid(),
  lapak_id      uuid not null references public.lapak (id) on delete cascade,
  user_id       uuid references public.profiles (id) on delete set null,
  author_name   text not null,            -- diisi otomatis dari profil (lihat trigger)
  rating        smallint not null check (rating between 1 and 5),
  body          text not null default '' check (char_length(body) <= 500),
  hidden        boolean not null default false,
  hidden_reason text,
  created_at    timestamptz not null default now(),
  unique (lapak_id, user_id)              -- satu ulasan per pengguna per lapak
);
create index reviews_lapak_idx on public.reviews (lapak_id, created_at desc);

-- --------------------------------------------------------------- laporan ----
create table public.reports (
  id            uuid primary key default gen_random_uuid(),
  seq           bigint generated always as identity,       -- untuk kode RP-001
  kind          text not null check (kind in ('news', 'review')),
  news_id       uuid references public.lapak_news (id) on delete cascade,
  review_id     uuid references public.reviews (id) on delete cascade,
  reporter_id   uuid references public.profiles (id) on delete set null,
  reason        text not null check (char_length(btrim(reason)) between 3 and 80),
  note          text check (char_length(note) <= 200),
  status        text not null default 'open' check (status in ('open', 'kept', 'hidden')),
  decision_note text,
  decided_by    uuid references public.profiles (id) on delete set null,
  decided_at    timestamptz,
  created_at    timestamptz not null default now(),
  constraint reports_target check (
    (kind = 'news'   and news_id   is not null and review_id is null) or
    (kind = 'review' and review_id is not null and news_id   is null)
  )
);
-- Satu pelapor hanya bisa melaporkan konten yang sama satu kali.
create unique index reports_once_news   on public.reports (reporter_id, news_id)
  where news_id is not null and reporter_id is not null;
create unique index reports_once_review on public.reports (reporter_id, review_id)
  where review_id is not null and reporter_id is not null;
create index reports_status_idx on public.reports (status, created_at desc);

-- ------------------------------------------------- informasi, aktivitas ----
create table public.info_items (
  id           uuid primary key default gen_random_uuid(),
  title        text not null check (char_length(btrim(title)) between 3 and 120),
  kind         text not null check (kind in ('panduan', 'artikel', 'pengumuman', 'kebijakan', 'bantuan')),
  audience     text not null default 'semua' check (audience in ('semua', 'pelanggan', 'mitra')),
  body         text not null default '',
  published    boolean not null default false,
  published_at timestamptz,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create table public.admin_activity (
  id         bigint generated always as identity primary key,
  admin_id   uuid references public.profiles (id) on delete set null,
  text       text not null,
  created_at timestamptz not null default now()
);

-- --------------------------------------------------------------- statistik ----
-- Hitungan harian (zona waktu WITA) agar ringan: dilihat, klik rute, klik WA.
create table public.lapak_daily_stats (
  lapak_id     uuid not null references public.lapak (id) on delete cascade,
  day          date not null,
  views        integer not null default 0,
  route_clicks integer not null default 0,
  wa_clicks    integer not null default 0,
  primary key (lapak_id, day)
);
