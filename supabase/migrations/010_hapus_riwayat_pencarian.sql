-- ============================================================================
-- Lalang — 010: hapus satu kata kunci dari riwayat pencarian (tahap 3B)
-- Membutuhkan tabel `search_history` dari 008/009. Aman dijalankan ulang.
-- ============================================================================

create or replace function public.delete_search(p_query text)
returns void language sql security definer set search_path = public as $$
  delete from public.search_history
   where user_id = auth.uid()
     and lower(btrim(query)) = lower(btrim(p_query));
$$;

revoke execute on function public.delete_search(text) from public, anon;
grant execute on function public.delete_search(text) to authenticated;
