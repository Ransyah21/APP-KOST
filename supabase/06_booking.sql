-- Jalankan di Supabase -> SQL Editor
create or replace function public.setujui_booking(p_booking_id public.booking.id%type)
returns void language plpgsql security definer set search_path = public as $$
declare b booking%rowtype;
begin
  if not exists (select 1 from profiles where id = auth.uid() and role = 'owner') then
    raise exception 'Hanya owner yang boleh';
  end if;
  select * into b from booking where id = p_booking_id for update;
  if not found or b.status <> 'pending' then
    raise exception 'Booking tidak ada atau sudah diproses';
  end if;
  -- kunci baris kamar supaya tidak bisa disetujui dua kali
  update kamar set status = 'terisi' where id = b.kamar_id and status = 'kosong';
  if not found then raise exception 'Kamar sudah terisi'; end if;
  update booking set status = 'disetujui' where id = b.id;
  update booking set status = 'ditolak'
   where kamar_id = b.kamar_id and status = 'pending';
end $$;

create or replace function public.checkout_booking(p_booking_id public.booking.id%type)
returns void language plpgsql security definer set search_path = public as $$
declare b booking%rowtype;
begin
  if not exists (select 1 from profiles where id = auth.uid() and role = 'owner') then
    raise exception 'Hanya owner yang boleh';
  end if;
  update booking set status = 'selesai'
   where id = p_booking_id and status = 'disetujui' returning * into b;
  if not found then raise exception 'Penghuni ini tidak sedang aktif'; end if;
  update kamar set status = 'kosong' where id = b.kamar_id;
end $$;
