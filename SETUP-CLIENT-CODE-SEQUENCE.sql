-- NOMOR CLIENT OTOMATIS BERURUTAN: CL000001, CL000002, ...
-- Jalankan SATU KALI di Supabase > SQL Editor setelah memastikan tabel clients kosong.
-- Script sengaja berhenti jika masih ada client agar nomor yang sudah dipakai tidak tertimpa.

begin;

-- Pastikan kolom kode tersedia.
alter table public.clients
  add column if not exists client_code text;

-- Reset hanya diizinkan jika semua client memang sudah dihapus.
do $$
begin
  if exists (select 1 from public.clients limit 1) then
    raise exception 'CLIENT_TABLE_NOT_EMPTY: Hapus/pindahkan semua data client terlebih dahulu sebelum reset nomor ke CL000001.';
  end if;
end;
$$;

-- Sequence database aman untuk pembuatan client secara bersamaan.
create sequence if not exists public.client_code_seq
  as bigint
  start with 1
  increment by 1
  minvalue 1;

-- Karena tabel sudah kosong sesuai permintaan, mulai lagi dari nomor 1.
alter sequence public.client_code_seq restart with 1;

-- Pastikan tidak ada dua client dengan kode yang sama.
create unique index if not exists clients_client_code_unique
  on public.clients (client_code);

-- Trigger berlaku untuk semua sumber insert (CRM maupun website Personal).
create or replace function public.assign_client_code()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.client_code is null or btrim(new.client_code) = '' then
    new.client_code := 'CL' || lpad(nextval('public.client_code_seq')::text, 6, '0');
  end if;
  return new;
end;
$$;

drop trigger if exists trg_assign_client_code on public.clients;
create trigger trg_assign_client_code
before insert on public.clients
for each row
execute function public.assign_client_code();

comment on column public.clients.client_code is
  'Nomor client otomatis berurutan dengan format CL000001; dibuat oleh trigger database.';

commit;

-- Verifikasi setelah script berhasil:
-- select client_code, full_name, created_at from public.clients order by created_at;
