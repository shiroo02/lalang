-- Lalang — 009: perbaikan 008 (riwayat pencarian). Aman dijalankan ulang.
-- Masalah di 008: ON CONFLICT (user_id, query) tidak punya constraint pasangannya
-- (record_search akan error), tabel tanpa RLS (riwayat semua orang bisa terbaca),
-- dan "as$$" tanpa spasi di get_search_history.

-- 1. Satu baris per (user, kata kunci); buang duplikat lama.
delete from public.search_history a using public.search_history b
 where a.user_id = b.user_id and a.query = b.query and a.ctid < b.ctid;
alter table public.search_history drop constraint if exists user_query_unique;
alter table public.search_history drop constraint if exists search_history_user_query_key;
alter table public.search_history add constraint search_history_user_query_key unique (user_id, query);
drop index if exists public.search_history_query_idx;

-- 2. RLS: hanya pemilik. Tulis lewat record_search, baca/hapus langsung.
alter table public.search_history enable row level security;
revoke all on table public.search_history from anon, authenticated;
grant select, delete on public.search_history to authenticated;
drop policy if exists search_history_own_select on public.search_history;
drop policy if exists search_history_own_delete on public.search_history;
create policy search_history_own_select on public.search_history for select to authenticated using (user_id = auth.uid());
create policy search_history_own_delete on public.search_history for delete to authenticated using (user_id = auth.uid());

-- 3. Fungsi.
create or replace function public.record_search(p_query text)
returns void language plpgsql security definer set search_path = public as $$
declare q text := left(btrim(coalesce(p_query, '')), 100);
begin
  if auth.uid() is null or q = '' then return; end if;
  insert into public.search_history (user_id, query) values (auth.uid(), q)
  on conflict (user_id, query) do update set created_at = now();
  -- simpan 20 terbaru saja
  delete from public.search_history
   where user_id = auth.uid()
     and id not in (select id from public.search_history where user_id = auth.uid()
                    order by created_at desc limit 20);
end $$;

create or replace function public.get_search_history()
returns table (query text, created_at timestamptz) language sql stable security invoker set search_path = public as $$
  select query, created_at from public.search_history
  where user_id = auth.uid() order by created_at desc limit 8;
$$;

revoke all on function public.record_search(text), public.get_search_history() from public, anon;
grant execute on function public.record_search(text), public.get_search_history() to authenticated;
