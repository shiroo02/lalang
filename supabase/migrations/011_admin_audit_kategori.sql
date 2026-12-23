-- ============================================================================
-- Lalang — 011: jejak audit admin & pengaman hapus kategori (tahap 4)
-- Jalankan setelah 001–010. Aman dijalankan ulang.
-- ============================================================================

-- 1. Perubahan informasi & kategori oleh admin otomatis tercatat.
create or replace function public.log_admin_change()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  r record;
begin
  if not public.is_admin() then return null; end if; -- mis. dari SQL Editor
  if tg_op = 'DELETE' then r := old; else r := new; end if;

  if tg_table_name = 'categories' then
    perform public.admin_log('Kategori ' || r.name ||
      case tg_op when 'INSERT' then ' ditambahkan.'
                 when 'DELETE' then ' dihapus.'
                 else ' diperbarui.' end);
  else
    perform public.admin_log('Informasi ' || r.title ||
      case when tg_op = 'DELETE' then ' dihapus.'
           when r.published then ' diterbitkan.'
           else ' disimpan sebagai draf.' end);
  end if;
  return null;
end $$;

drop trigger if exists categories_audit on public.categories;
create trigger categories_audit after insert or update or delete on public.categories
  for each row execute function public.log_admin_change();
drop trigger if exists info_audit on public.info_items;
create trigger info_audit after insert or update or delete on public.info_items
  for each row execute function public.log_admin_change();

-- 2. Kategori yang masih dipakai lapak tidak bisa dihapus: lapak akan
--    kehilangan kategorinya dan tidak bisa dipulihkan lewat "Urungkan".
create or replace function public.prevent_used_category_delete()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  n integer;
begin
  select count(*) into n from public.lapak where category_id = old.id;
  if n > 0 then
    raise exception 'Kategori ini dipakai % lapak. Nonaktifkan saja.', n;
  end if;
  return old;
end $$;

drop trigger if exists categories_in_use on public.categories;
create trigger categories_in_use before delete on public.categories
  for each row execute function public.prevent_used_category_delete();

-- 3. Setiap ekspor data tercatat (teks ditentukan server).
create or replace function public.admin_log_export(p_format text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then
    raise exception 'Akses ditolak' using errcode = '42501';
  end if;
  if p_format is null or p_format not in ('pdf', 'xlsx') then
    raise exception 'Format ekspor tidak valid';
  end if;
  perform public.admin_log('Ekspor data (' || upper(p_format) || ') dibuat.');
end $$;

revoke all on function public.log_admin_change(), public.prevent_used_category_delete(),
  public.admin_log_export(text) from public, anon, authenticated;
grant execute on function public.admin_log_export(text) to authenticated;
