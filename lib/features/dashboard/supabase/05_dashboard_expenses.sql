-- =====================================================================
-- Modul 5: Dashboard & Laporan  (tabel expenses + RLS + fungsi ringkasan)
-- Prasyarat: tabel users, kost, rooms, bookings, bills, payments sudah ada
-- (dibuat anggota 1-3). Jalankan di Supabase > SQL Editor.
-- =====================================================================

-- Helper role (aman dijalankan ulang; anggota 1 boleh sudah membuatnya)
create or replace function public.is_owner()
returns boolean
language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.users where id = auth.uid() and role = 'owner'
  );
$$;

-- 1) Tabel pengeluaran (sesuai ERD bagian 5.1)
create table if not exists public.expenses (
  id            uuid primary key default gen_random_uuid(),
  kost_id       uuid not null references public.kost(id) on delete cascade,
  kategori      text not null,
  deskripsi     text,
  jumlah        numeric not null check (jumlah > 0),
  tanggal       date not null default current_date,
  dicatat_oleh  uuid not null default auth.uid() references public.users(id)
);

create index if not exists expenses_kost_tanggal_idx
  on public.expenses (kost_id, tanggal);

-- 2) RLS: hanya owner dari kost tersebut; penghuni tidak punya akses
alter table public.expenses enable row level security;

drop policy if exists expenses_owner_all on public.expenses;
create policy expenses_owner_all on public.expenses
  for all
  using (
    exists (select 1 from public.kost k
            where k.id = expenses.kost_id and k.owner_id = auth.uid())
  )
  with check (
    exists (select 1 from public.kost k
            where k.id = expenses.kost_id and k.owner_id = auth.uid())
  );

-- 3) Ringkasan per bulan untuk satu tahun (dipakai dashboard + grafik)
--    Pemasukan  = jumlah tagihan yang pembayarannya berstatus 'diterima'
--    Pengeluaran = jumlah di tabel expenses
--    security invoker -> RLS tetap berlaku; ditambah cek kepemilikan kost.
create or replace function public.ringkasan_bulanan(p_kost_id uuid, p_tahun int)
returns table (bulan int, pemasukan numeric, pengeluaran numeric)
language sql stable
security invoker
set search_path = public
as $$
  with bulan as (
    select generate_series(1, 12) as b
  ),
  masuk as (
    select extract(month from coalesce(p.verified_at, p.tanggal_bayar))::int as b,
           sum(bl.jumlah) as total
    from payments p
    join bills    bl on bl.id = p.bill_id
    join bookings bk on bk.id = bl.booking_id
    join rooms    r  on r.id  = bk.room_id
    where p.status = 'diterima'
      and r.kost_id = p_kost_id
      and extract(year from coalesce(p.verified_at, p.tanggal_bayar))::int = p_tahun
    group by 1
  ),
  keluar as (
    select extract(month from e.tanggal)::int as b, sum(e.jumlah) as total
    from expenses e
    where e.kost_id = p_kost_id
      and extract(year from e.tanggal)::int = p_tahun
    group by 1
  )
  select bulan.b,
         coalesce(masuk.total, 0),
         coalesce(keluar.total, 0)
  from bulan
  left join masuk  on masuk.b  = bulan.b
  left join keluar on keluar.b = bulan.b
  where exists (select 1 from kost k
                where k.id = p_kost_id and k.owner_id = auth.uid())
  order by bulan.b;
$$;

grant execute on function public.ringkasan_bulanan(uuid, int) to authenticated;
