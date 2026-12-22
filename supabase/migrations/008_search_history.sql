-- ============================================================================
-- Lalang — 008: search history table
-- Menyimpan riwayat pencarian pelanggan per akun
-- ============================================================================

create table public.search_history (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references public.profiles (id) on delete cascade,
  query        text not null check (char_length(btrim(query)) between 1 and 100),
  created_at   timestamptz not null default now(),
  constraint user_query_unique unique (user_id, query, created_at)
);

create index search_history_user_idx on public.search_history (user_id, created_at desc);
create index search_history_query_idx on public.search_history (query);

-- RPC: Catat pencarian baru
create or replace function public.record_search(p_query text)
returns void language plpgsql security definer set search_path = public as $$
begin
  insert into public.search_history (user_id, query)
  values (auth.uid(), p_query)
  on conflict (user_id, query) do nothing;
end $$;

-- RPC: Ambil riwayat pencarian
create or replace function public.get_search_history()
returns table (query text, created_at timestamptz) language sql stable security invoker set search_path = public as $$
  select query, created_at
  from public.search_history
  where user_id = auth.uid()
  order by created_at desc
  limit 8;
$$;
