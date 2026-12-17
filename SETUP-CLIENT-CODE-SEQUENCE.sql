-- NOMOR CLIENT BERURUTAN DENGAN PENGGUNAAN ULANG NOMOR TERKOSONG
-- Contoh: jika CL000001 dihapus sementara CL000002 masih ada,
-- client baru berikutnya akan mendapat CL000001.
-- Jalankan SATU KALI di Supabase > SQL Editor.

begin;

alter table public.clients
  add column if not exists client_code text;

-- Pastikan satu kode hanya dimiliki satu client.
create unique index if not exists clients_client_code_unique
  on public.clients (client_code);

-- Trigger database berlaku untuk insert dari CRM maupun website Personal.
create or replace function public.assign_client_code()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  next_code_number bigint;
begin
  -- Serialisasi proses insert agar dua pendaftaran bersamaan
  -- tidak memilih nomor kosong yang sama.
  perform pg_advisory_xact_lock(7412026, 1);

  -- Cari nomor terkecil yang belum dipakai, dimulai dari 1.
  select coalesce(min(candidate), 1)
    into next_code_number
  from generate_series(
    1,
    coalesce(
      (
        select max(substring(c.client_code from '^CL([0-9]+)$')::bigint)
        from public.clients c
        where c.client_code ~ '^CL[0-9]+$'
      ),
      0
    ) + 1
  ) as gs(candidate)
  where not exists (
    select 1
    from public.clients c
    where c.client_code = 'CL' || lpad(candidate::text, 6, '0')
  );

  -- Selalu buat kode di database; abaikan kode random dari aplikasi lama.
  new.client_code := 'CL' || lpad(next_code_number::text, 6, '0');
  return new;
end;
$$;

drop trigger if exists trg_assign_client_code on public.clients;
create trigger trg_assign_client_code
before insert on public.clients
for each row
execute function public.assign_client_code();

comment on column public.clients.client_code is
  'Nomor client CL berurutan; nomor terendah yang kosong digunakan kembali otomatis.';

commit;

-- Verifikasi:
-- select client_code, full_name, created_at
-- from public.clients
-- order by client_code;
