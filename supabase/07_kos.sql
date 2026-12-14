-- =====================================================================
-- 07_kos.sql : Multi-Kos, Kode Kos, Verifikasi Pemilik, RLS per Kos,
--              Anti-Double-Approve Booking, Check-Out Penghuni, & Dashboard
-- Jalankan file ini di Supabase Dashboard -> SQL Editor -> Run.
-- Aman dijalankan ulang (idempotent).
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- 1. TABEL UTAMA: public.kos
-- ---------------------------------------------------------------------
create table if not exists public.kos (
  id              uuid primary key default gen_random_uuid(),
  kode            text unique not null,
  nama            text not null,
  nama_owner      text,
  no_wa           text,
  alamat          text,
  patokan         text,
  link_maps       text,
  foto_depan_url  text,
  bank            text,
  no_rekening     text,
  atas_nama       text,
  status          text not null default 'menunggu_verifikasi'
                  check (status in ('menunggu_verifikasi', 'disetujui', 'ditolak')),
  catatan_admin   text,
  owner_id        uuid references auth.users(id) on delete set null,
  created_at      timestamptz not null default now()
);

create index if not exists kos_owner_idx on public.kos (owner_id);
create index if not exists kos_kode_upper_idx on public.kos (upper(kode));

-- ---------------------------------------------------------------------
-- 2. TAMBAH KOLOM kos_id DI TABEL TERKAIT & UPDATE CONSTRAINT
-- ---------------------------------------------------------------------
alter table public.profiles
  add column if not exists kos_id uuid references public.kos(id) on delete set null;

alter table public.kamar
  add column if not exists kos_id uuid references public.kos(id) on delete cascade;

alter table public.booking
  add column if not exists kos_id uuid references public.kos(id) on delete cascade;

alter table public.complaints
  add column if not exists kos_id uuid references public.kos(id) on delete cascade;

-- Pastikan tabel expenses tersedia dan punya kolom kos_id (uuid)
create table if not exists public.expenses (
  id            uuid primary key default gen_random_uuid(),
  kos_id        uuid references public.kos(id) on delete cascade,
  kategori      text not null,
  deskripsi     text,
  jumlah        numeric not null check (jumlah > 0),
  tanggal       date not null default current_date,
  dicatat_oleh  uuid default auth.uid() references auth.users(id) on delete set null,
  created_at    timestamptz not null default now()
);

alter table public.expenses
  add column if not exists kos_id uuid references public.kos(id) on delete cascade;

create index if not exists expenses_kos_tanggal_idx on public.expenses (kos_id, tanggal);

-- Jika expenses sebelumnya punya kolom kost_id NOT NULL, longgarkan agar insert via kos_id sukses
do $$
begin
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'expenses' and column_name = 'kost_id'
  ) then
    execute 'alter table public.expenses alter column kost_id drop not null';
  end if;
end $$;

-- Izinkan status 'selesai' pada booking (untuk fitur Penghuni Keluar / Check-out)
do $$
declare
  c_name text;
begin
  for c_name in
    select conname
    from pg_constraint
    where conrelid = 'public.booking'::regclass
      and contype = 'c'
      and pg_get_constraintdef(oid) ilike '%status%'
  loop
    execute format('alter table public.booking drop constraint %I', c_name);
  end loop;

  alter table public.booking
    add constraint booking_status_check
    check (status in ('pending', 'disetujui', 'ditolak', 'selesai'));
end $$;

-- Ubah unique constraint nomor kamar dari global menjadi per-kos (kos_id, lower(nomor))
do $$
declare
  c_name text;
begin
  for c_name in
    select conname
    from pg_constraint
    where conrelid = 'public.kamar'::regclass
      and contype = 'u'
      and pg_get_constraintdef(oid) ilike '%nomor%'
  loop
    execute format('alter table public.kamar drop constraint %I', c_name);
  end loop;
end $$;

create unique index if not exists kamar_kos_nomor_uidx
  on public.kamar (kos_id, lower(nomor));

-- ---------------------------------------------------------------------
-- 3. MIGRASI DATA LAMA AGAR PEMILIK & PENGHUNI SAAT INI TIDAK TERKUNCI
-- ---------------------------------------------------------------------
do $$
declare
  v_kos_id uuid;
  v_owner_id uuid;
  v_nama text := 'Kos Utama';
  v_nama_owner text;
  v_no_wa text;
  v_alamat text;
  v_patokan text;
  v_bank text;
  v_no_rek text;
  v_atas_nama text;
begin
  -- Jika sudah ada kos, ambil salah satu untuk backfill data yatim (null kos_id)
  select id into v_kos_id from public.kos order by created_at asc limit 1;

  if v_kos_id is null then
    -- Cari owner existing di profiles
    select id into v_owner_id
    from public.profiles
    where role = 'owner'
    order by created_at asc nulls last
    limit 1;

    -- Ambil info dari pengaturan_kos id=1 jika tabelnya ada
    if to_regclass('public.pengaturan_kos') is not null then
      execute $q$
        select coalesce(nullif(trim(nama_kos), ''), 'Kos Utama'),
               nama_owner, no_wa, alamat, patokan, bank, no_rekening, atas_nama
        from public.pengaturan_kos
        where id = 1
        limit 1
      $q$ into v_nama, v_nama_owner, v_no_wa, v_alamat, v_patokan, v_bank, v_no_rek, v_atas_nama;
    end if;

    -- Buat kos awal langsung disetujui jika memang sudah ada owner / kamar / pengaturan
    if v_owner_id is not null or exists (select 1 from public.kamar limit 1) then
      insert into public.kos (
        kode, nama, nama_owner, no_wa, alamat, patokan,
        bank, no_rekening, atas_nama, status, owner_id
      )
      values (
        'KOS-0001',
        coalesce(v_nama, 'Kos Utama'),
        v_nama_owner, v_no_wa, v_alamat, v_patokan,
        v_bank, v_no_rek, v_atas_nama, 'disetujui', v_owner_id
      )
      returning id into v_kos_id;
    end if;
  end if;

  if v_kos_id is not null then
    update public.profiles set kos_id = v_kos_id where kos_id is null;
    update public.kamar set kos_id = v_kos_id where kos_id is null;
    update public.booking b
    set kos_id = coalesce(
      (select k.kos_id from public.kamar k where k.id = b.kamar_id),
      v_kos_id
    )
    where b.kos_id is null;
    update public.complaints set kos_id = v_kos_id where kos_id is null;
    update public.expenses set kos_id = v_kos_id where kos_id is null;
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 4. TUTUP CELAH PRIVILEGE ESCALATION DI REGISTER TRIGGER
-- ---------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_username text;
  v_nama text;
  v_no_hp text;
begin
  v_username := lower(trim(coalesce(new.raw_user_meta_data->>'username', split_part(new.email, '@', 1))));
  v_nama := trim(coalesce(new.raw_user_meta_data->>'nama', v_username));
  v_no_hp := nullif(trim(coalesce(new.raw_user_meta_data->>'no_hp', '')), '');

  -- Role SELALU dipaksa 'penghuni' agar tidak bisa disuntik lewat metadata register
  insert into public.profiles (id, username, nama, no_hp, role, kos_id)
  values (new.id, v_username, v_nama, v_no_hp, 'penghuni', null)
  on conflict (id) do nothing;

  return new;
end;
$$;

-- ---------------------------------------------------------------------
-- 5. FUNGSI HELPER KEAMANAN (SECURITY DEFINER)
-- ---------------------------------------------------------------------
create or replace function public.my_kos_id()
returns uuid
language sql
stable
security definer
set search_path = public
as $$
  select kos_id from public.profiles where id = auth.uid();
$$;

create or replace function public.is_owner()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and lower(role) = 'owner'
  );
$$;

create or replace function public.is_verified_owner_of(p_kos_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.kos
    where id = p_kos_id
      and owner_id = auth.uid()
      and status = 'disetujui'
  );
$$;

create or replace function public.generate_kode_kos()
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_chars text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  v_kode text;
  i int;
begin
  loop
    v_kode := 'KOS-';
    for i in 1..4 loop
      v_kode := v_kode || substr(v_chars, floor(random() * length(v_chars) + 1)::int, 1);
    end loop;
    exit when not exists (select 1 from public.kos where upper(kode) = upper(v_kode));
  end loop;
  return v_kode;
end;
$$;

-- ---------------------------------------------------------------------
-- 6. RPC MULTI-KOS, BOOKING ATOMIK, CHECK-OUT, & DASHBOARD
-- ---------------------------------------------------------------------

-- A. Calon penghuni gabung kos pakai Kode Kos
create or replace function public.gabung_kos(p_kode text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_kos public.kos%rowtype;
begin
  if v_uid is null then
    raise exception 'Anda harus login terlebih dahulu.';
  end if;

  if p_kode is null or trim(p_kode) = '' then
    raise exception 'Kode kos wajib diisi.';
  end if;

  select * into v_kos
  from public.kos
  where upper(kode) = upper(trim(p_kode))
  limit 1;

  if not found then
    raise exception 'Kode kos "%" tidak ditemukan.', trim(p_kode);
  end if;

  if v_kos.status <> 'disetujui' then
    raise exception 'Kos ini belum aktif atau masih menunggu verifikasi admin.';
  end if;

  -- Cegah owner berpindah jadi penghuni kos lain secara tidak sengaja
  if exists (
    select 1 from public.kos
    where owner_id = v_uid and status in ('menunggu_verifikasi', 'disetujui')
  ) then
    raise exception 'Akun pemilik kos tidak dapat bergabung sebagai penghuni kos lain.';
  end if;

  update public.profiles
  set kos_id = v_kos.id
  where id = v_uid;

  return to_jsonb(v_kos);
end;
$$;

grant execute on function public.gabung_kos(text) to authenticated;

-- B. Pemilik baru mendaftarkan kos (anti-spam: 1 user maks 1 kos aktif/pending, butuh verifikasi admin)
create or replace function public.buat_kos(
  p_nama text,
  p_nama_owner text,
  p_no_wa text,
  p_alamat text,
  p_patokan text default null,
  p_link_maps text default null,
  p_foto_depan_url text default null,
  p_bank text default null,
  p_no_rekening text default null,
  p_atas_nama text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_existing public.kos%rowtype;
  v_kos public.kos%rowtype;
  v_kode text;
begin
  if v_uid is null then
    raise exception 'Anda harus login terlebih dahulu.';
  end if;

  if coalesce(trim(p_nama), '') = '' or coalesce(trim(p_alamat), '') = '' or coalesce(trim(p_no_wa), '') = '' then
    raise exception 'Nama kos, alamat, dan nomor WhatsApp wajib diisi.';
  end if;

  -- Cegah jika user sudah jadi penghuni aktif dengan booking disetujui
  if exists (
    select 1 from public.booking
    where user_id = v_uid and status = 'disetujui'
  ) then
    raise exception 'Anda sedang terdaftar sebagai penghuni aktif di sebuah kos.';
  end if;

  select * into v_existing
  from public.kos
  where owner_id = v_uid
  order by created_at desc
  limit 1;

  if found then
    if v_existing.status in ('menunggu_verifikasi', 'disetujui') then
      raise exception 'Anda sudah mendaftarkan kos sebelumnya (kode: %).', v_existing.kode;
    end if;

    -- Jika sebelumnya ditolak, izinkan pengajuan ulang dengan update baris yang sama
    update public.kos
    set nama = trim(p_nama),
        nama_owner = nullif(trim(p_nama_owner), ''),
        no_wa = trim(p_no_wa),
        alamat = trim(p_alamat),
        patokan = nullif(trim(p_patokan), ''),
        link_maps = nullif(trim(p_link_maps), ''),
        foto_depan_url = coalesce(nullif(trim(p_foto_depan_url), ''), foto_depan_url),
        bank = nullif(trim(p_bank), ''),
        no_rekening = nullif(trim(p_no_rekening), ''),
        atas_nama = nullif(trim(p_atas_nama), ''),
        status = 'menunggu_verifikasi',
        catatan_admin = null
    where id = v_existing.id
    returning * into v_kos;
  else
    v_kode := public.generate_kode_kos();
    insert into public.kos (
      kode, nama, nama_owner, no_wa, alamat, patokan,
      link_maps, foto_depan_url, bank, no_rekening, atas_nama,
      status, owner_id
    )
    values (
      v_kode,
      trim(p_nama),
      nullif(trim(p_nama_owner), ''),
      trim(p_no_wa),
      trim(p_alamat),
      nullif(trim(p_patokan), ''),
      nullif(trim(p_link_maps), ''),
      nullif(trim(p_foto_depan_url), ''),
      nullif(trim(p_bank), ''),
      nullif(trim(p_no_rekening), ''),
      nullif(trim(p_atas_nama), ''),
      'menunggu_verifikasi',
      v_uid
    )
    returning * into v_kos;
  end if;

  update public.profiles
  set role = 'owner',
      kos_id = v_kos.id
  where id = v_uid;

  return to_jsonb(v_kos);
end;
$$;

grant execute on function public.buat_kos(text, text, text, text, text, text, text, text, text, text) to authenticated;

-- C. Keluar dari kos sementara (hanya untuk calon penghuni sebelum disetujui)
create or replace function public.keluar_kos()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Belum login.';
  end if;

  if exists (select 1 from public.kos where owner_id = v_uid) then
    raise exception 'Pemilik kos tidak bisa keluar dari kos miliknya.';
  end if;

  if exists (select 1 from public.booking where user_id = v_uid and status = 'disetujui') then
    raise exception 'Anda masih berstatus penghuni aktif. Minta owner untuk check-out terlebih dahulu.';
  end if;

  update public.profiles set kos_id = null where id = v_uid;
end;
$$;

grant execute on function public.keluar_kos() to authenticated;

-- D. Setujui booking secara atomik (cegah double approve + auto-tolak pengajuan lain di kamar sama)
create or replace function public.setujui_booking(p_booking_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_booking public.booking%rowtype;
  v_kamar public.kamar%rowtype;
begin
  select * into v_booking
  from public.booking
  where id = p_booking_id
  for update;

  if not found then
    raise exception 'Data booking tidak ditemukan.';
  end if;

  if not public.is_verified_owner_of(v_booking.kos_id) then
    raise exception 'Anda tidak memiliki izin untuk menyetujui booking kos ini.';
  end if;

  if v_booking.status <> 'pending' then
    raise exception 'Booking ini sudah diproses sebelumnya (status: %).', v_booking.status;
  end if;

  select * into v_kamar
  from public.kamar
  where id = v_booking.kamar_id
  for update;

  if not found then
    raise exception 'Data kamar tidak ditemukan.';
  end if;

  if lower(v_kamar.status) <> 'kosong' then
    raise exception 'Kamar % sudah berstatus terisi!', v_kamar.nomor;
  end if;

  update public.booking
  set status = 'disetujui'
  where id = v_booking.id;

  update public.kamar
  set status = 'terisi'
  where id = v_kamar.id;

  -- Tolak otomatis semua booking pending lain di kamar yang sama
  update public.booking
  set status = 'ditolak'
  where kamar_id = v_kamar.id
    and id <> v_booking.id
    and status = 'pending';
end;
$$;

grant execute on function public.setujui_booking(uuid) to authenticated;

-- E. Check-out penghuni / Penghuni Keluar (cegah jika masih ada tagihan belum lunas)
create or replace function public.checkout_booking(p_booking_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_booking public.booking%rowtype;
  v_unpaid int;
begin
  select * into v_booking
  from public.booking
  where id = p_booking_id
  for update;

  if not found then
    raise exception 'Data booking tidak ditemukan.';
  end if;

  if not public.is_verified_owner_of(v_booking.kos_id) then
    raise exception 'Anda tidak memiliki izin untuk memproses check-out kos ini.';
  end if;

  if v_booking.status <> 'disetujui' then
    raise exception 'Hanya booking berstatus disetujui yang dapat di-checkout.';
  end if;

  select count(*) into v_unpaid
  from public.bills
  where booking_id = v_booking.id
    and status <> 'lunas';

  if v_unpaid > 0 then
    raise exception 'Tidak dapat check-out: penghuni masih memiliki % tagihan belum lunas.', v_unpaid;
  end if;

  update public.booking
  set status = 'selesai'
  where id = v_booking.id;

  update public.kamar
  set status = 'kosong'
  where id = v_booking.kamar_id;
end;
$$;

grant execute on function public.checkout_booking(uuid) to authenticated;

-- E2. Pindah kamar oleh owner secara atomik (kamar lama -> kosong, kamar baru -> terisi)
create or replace function public.pindah_kamar(p_booking_id uuid, p_kamar_baru_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_booking record;
  v_new_room record;
begin
  select * into v_booking
  from public.booking
  where id = p_booking_id
  for update;

  if not found then
    raise exception 'Data booking tidak ditemukan.';
  end if;

  if not public.is_verified_owner_of(v_booking.kos_id) then
    raise exception 'Anda tidak memiliki izin memindahkan kamar pada kos ini.';
  end if;

  if v_booking.status <> 'disetujui' then
    raise exception 'Hanya penghuni dengan booking disetujui yang dapat dipindahkan kamarnya.';
  end if;

  if v_booking.kamar_id = p_kamar_baru_id then
    raise exception 'Pilih kamar tujuan yang berbeda dari kamar saat ini.';
  end if;

  select * into v_new_room
  from public.kamar
  where id = p_kamar_baru_id
    and kos_id = v_booking.kos_id
  for update;

  if not found then
    raise exception 'Kamar tujuan tidak ditemukan di kos ini.';
  end if;

  if lower(v_new_room.status) <> 'kosong' then
    raise exception 'Kamar tujuan (%) sudah terisi!', v_new_room.nomor;
  end if;

  update public.kamar
  set status = 'kosong'
  where id = v_booking.kamar_id;

  update public.kamar
  set status = 'terisi'
  where id = p_kamar_baru_id;

  update public.booking
  set kamar_id = p_kamar_baru_id
  where id = v_booking.id;

  update public.booking
  set status = 'ditolak'
  where kamar_id = p_kamar_baru_id
    and id <> v_booking.id
    and status = 'pending';
end;
$$;

grant execute on function public.pindah_kamar(uuid, uuid) to authenticated;

-- F. Ringkasan bulanan untuk Dashboard & Laporan (berbasis kos_id uuid)
drop function if exists public.ringkasan_bulanan(int);
drop function if exists public.ringkasan_bulanan(uuid, int);

create or replace function public.ringkasan_bulanan(p_kos_id uuid, p_tahun int)
returns table (bulan int, pemasukan numeric, pengeluaran numeric)
language sql
stable
security definer
set search_path = public
as $$
  with bulan as (
    select generate_series(1, 12) as b
  ),
  masuk as (
    select extract(month from coalesce(p.verified_at, p.tanggal_bayar))::int as b,
           sum(bl.jumlah) as total
    from public.payments p
    join public.bills bl on bl.id = p.bill_id
    join public.booking bk on bk.id = bl.booking_id
    join public.kamar km on km.id = bk.kamar_id
    where p.status = 'diterima'
      and km.kos_id = p_kos_id
      and extract(year from coalesce(p.verified_at, p.tanggal_bayar))::int = p_tahun
    group by 1
  ),
  keluar as (
    select extract(month from e.tanggal)::int as b,
           sum(e.jumlah) as total
    from public.expenses e
    where e.kos_id = p_kos_id
      and extract(year from e.tanggal)::int = p_tahun
    group by 1
  )
  select bulan.b,
         coalesce(masuk.total, 0),
         coalesce(keluar.total, 0)
  from bulan
  left join masuk on masuk.b = bulan.b
  left join keluar on keluar.b = bulan.b
  where public.is_verified_owner_of(p_kos_id)
  order by bulan.b;
$$;

grant execute on function public.ringkasan_bulanan(uuid, int) to authenticated;

-- ---------------------------------------------------------------------
-- 7. ROW LEVEL SECURITY (RLS) PER KOS UNTUK SEMUA TABEL
-- ---------------------------------------------------------------------
do $$
declare
  t text;
  pol record;
begin
  foreach t in array array['kos', 'profiles', 'kamar', 'booking', 'bills', 'payments', 'complaints', 'expenses']
  loop
    execute format('alter table public.%I enable row level security', t);
    for pol in
      select policyname from pg_policies where schemaname = 'public' and tablename = t
    loop
      execute format('drop policy if exists %I on public.%I', pol.policyname, t);
    end loop;
  end loop;
end $$;

-- A. Policies: public.kos
create policy kos_select_member_or_owner on public.kos
  for select to authenticated
  using (
    owner_id = auth.uid()
    or (id = public.my_kos_id() and status = 'disetujui')
  );

create policy kos_update_owner on public.kos
  for update to authenticated
  using (owner_id = auth.uid() and status = 'disetujui')
  with check (owner_id = auth.uid() and status = 'disetujui');

-- B. Policies: public.profiles
create policy profiles_select_self_or_kos on public.profiles
  for select to authenticated
  using (
    id = auth.uid()
    or (public.is_owner() and kos_id = public.my_kos_id())
  );

create policy profiles_update_self on public.profiles
  for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- C. Policies: public.kamar
create policy kamar_select_same_kos on public.kamar
  for select to authenticated
  using (
    kos_id = public.my_kos_id()
    and exists (select 1 from public.kos k where k.id = kamar.kos_id and k.status = 'disetujui')
  );

create policy kamar_owner_all on public.kamar
  for all to authenticated
  using (public.is_verified_owner_of(kos_id))
  with check (public.is_verified_owner_of(kos_id));

-- D. Policies: public.booking
create policy booking_select_same_kos on public.booking
  for select to authenticated
  using (
    user_id = auth.uid()
    or public.is_verified_owner_of(kos_id)
  );

create policy booking_insert_tenant on public.booking
  for insert to authenticated
  with check (
    user_id = auth.uid()
    and kos_id = public.my_kos_id()
    and not exists (
      select 1 from public.booking b2
      where b2.user_id = auth.uid()
        and b2.status = 'disetujui'
    )
    and exists (
      select 1 from public.kamar km
      where km.id = booking.kamar_id
        and km.kos_id = booking.kos_id
        and lower(km.status) = 'kosong'
    )
  );

create policy booking_update_owner on public.booking
  for update to authenticated
  using (public.is_verified_owner_of(kos_id))
  with check (public.is_verified_owner_of(kos_id));

-- E. Policies: public.bills
create policy bills_select_tenant_or_owner on public.bills
  for select to authenticated
  using (
    exists (
      select 1 from public.booking bk
      where bk.id = bills.booking_id
        and (bk.user_id = auth.uid() or public.is_verified_owner_of(bk.kos_id))
    )
  );

create policy bills_owner_insert on public.bills
  for insert to authenticated
  with check (
    exists (
      select 1 from public.booking bk
      where bk.id = bills.booking_id
        and public.is_verified_owner_of(bk.kos_id)
    )
  );

create policy bills_update_tenant_or_owner on public.bills
  for update to authenticated
  using (
    exists (
      select 1 from public.booking bk
      where bk.id = bills.booking_id
        and (bk.user_id = auth.uid() or public.is_verified_owner_of(bk.kos_id))
    )
  )
  with check (
    exists (
      select 1 from public.booking bk
      where bk.id = bills.booking_id
        and (bk.user_id = auth.uid() or public.is_verified_owner_of(bk.kos_id))
    )
  );

-- F. Policies: public.payments
create policy payments_select_tenant_or_owner on public.payments
  for select to authenticated
  using (
    exists (
      select 1 from public.bills bl
      join public.booking bk on bk.id = bl.booking_id
      where bl.id = payments.bill_id
        and (bk.user_id = auth.uid() or public.is_verified_owner_of(bk.kos_id))
    )
  );

create policy payments_insert_tenant on public.payments
  for insert to authenticated
  with check (
    exists (
      select 1 from public.bills bl
      join public.booking bk on bk.id = bl.booking_id
      where bl.id = payments.bill_id
        and bk.user_id = auth.uid()
    )
  );

create policy payments_update_owner on public.payments
  for update to authenticated
  using (
    exists (
      select 1 from public.bills bl
      join public.booking bk on bk.id = bl.booking_id
      where bl.id = payments.bill_id
        and public.is_verified_owner_of(bk.kos_id)
    )
  )
  with check (
    exists (
      select 1 from public.bills bl
      join public.booking bk on bk.id = bl.booking_id
      where bl.id = payments.bill_id
        and public.is_verified_owner_of(bk.kos_id)
    )
  );

-- G. Policies: public.complaints
create policy complaints_select_tenant_or_owner on public.complaints
  for select to authenticated
  using (
    penghuni_id = auth.uid()
    or public.is_verified_owner_of(kos_id)
  );

create policy complaints_insert_tenant on public.complaints
  for insert to authenticated
  with check (
    penghuni_id = auth.uid()
    and kos_id = public.my_kos_id()
  );

create policy complaints_update_owner on public.complaints
  for update to authenticated
  using (public.is_verified_owner_of(kos_id))
  with check (public.is_verified_owner_of(kos_id));

-- H. Policies: public.expenses
create policy expenses_owner_all on public.expenses
  for all to authenticated
  using (public.is_verified_owner_of(kos_id))
  with check (public.is_verified_owner_of(kos_id));

-- ---------------------------------------------------------------------
-- 8. STORAGE BUCKET 'foto-kamar' & 'bukti-bayar'
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('foto-kamar', 'foto-kamar', true)
on conflict (id) do update set public = true;

insert into storage.buckets (id, name, public)
values ('bukti-bayar', 'bukti-bayar', false)
on conflict (id) do nothing;

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects' and policyname = 'foto_kamar_public_read'
  ) then
    create policy foto_kamar_public_read on storage.objects
      for select to public
      using (bucket_id = 'foto-kamar');
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects' and policyname = 'foto_kamar_auth_write'
  ) then
    create policy foto_kamar_auth_write on storage.objects
      for all to authenticated
      using (bucket_id = 'foto-kamar')
      with check (bucket_id = 'foto-kamar');
  end if;

  if not exists (
    select 1 from pg_policies
    where schemaname = 'storage' and tablename = 'objects' and policyname = 'bukti_bayar_auth_all'
  ) then
    create policy bukti_bayar_auth_all on storage.objects
      for all to authenticated
      using (bucket_id = 'bukti-bayar')
      with check (bucket_id = 'bukti-bayar');
  end if;
end $$;
