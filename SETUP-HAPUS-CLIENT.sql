-- FITUR HAPUS CLIENT PERMANEN (AMAN)
-- Jalankan satu kali di Supabase > SQL Editor.
-- Hanya Super Admin aktif yang boleh menghapus client.
-- Client yang sudah memiliki konsultasi atau activity log tidak boleh dihapus;
-- gunakan Nonaktifkan agar riwayat dan dokumen tetap aman.

create or replace function public.delete_client_if_unused(p_client_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_user_id uuid;
  v_role text;
  v_consultation_count integer;
  v_activity_count integer;
  v_deleted_id uuid;
begin
  v_user_id := auth.uid();
  if v_user_id is null then
    raise exception 'SUPER_ADMIN_ONLY: login diperlukan.';
  end if;

  select role into v_role
  from public.admin_profiles
  where user_id = v_user_id and is_active is distinct from false
  limit 1;

  if v_role is distinct from 'super_admin' then
    raise exception 'SUPER_ADMIN_ONLY: hanya Super Admin yang boleh menghapus client.';
  end if;

  if not exists (select 1 from public.clients where id = p_client_id) then
    raise exception 'CLIENT_NOT_FOUND: client tidak ditemukan.';
  end if;

  select count(*) into v_consultation_count
  from public.consultations where client_id = p_client_id;

  select count(*) into v_activity_count
  from public.activity_logs where client_id = p_client_id;

  if v_consultation_count > 0 or v_activity_count > 0 then
    raise exception 'CLIENT_HAS_HISTORY: client memiliki konsultasi atau riwayat aktivitas.';
  end if;

  delete from public.clients where id = p_client_id returning id into v_deleted_id;
  if v_deleted_id is null then
    raise exception 'CLIENT_NOT_FOUND: client tidak berhasil dihapus.';
  end if;

  return jsonb_build_object('success', true, 'deleted_client_id', v_deleted_id);
end;
$$;

revoke all on function public.delete_client_if_unused(uuid) from public;
grant execute on function public.delete_client_if_unused(uuid) to authenticated;

comment on function public.delete_client_if_unused(uuid) is
'Permanently deletes a client only when called by an active super_admin and when the client has no consultations or activity history.';
