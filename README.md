# Aplikasi Manajemen Kos (`kos_app`)

Aplikasi manajemen kos-kosan berbasis **Flutter** dan **Supabase** dengan arsitektur multi-kos (kode kos unik & verifikasi pemilik kos).

## Fitur Utama

- **Autentikasi & Multi-Kos (`lib/features/login/`)**
  - Login dengan username & password, daftar akun penghuni.
  - Gerbang Kos (`KosGateScreen`):
    - **Calon Penghuni**: gabung ke kos menggunakan **Kode Kos** (`KOS-XXXX`).
    - **Pemilik Kos Baru**: daftar kos baru beserta foto tampak depan & link Google Maps (status awal `menunggu_verifikasi` admin untuk mencegah akun spam).
- **Kamar & Booking (`lib/features/kamar/`)**
  - Daftar & detail kamar (banyak foto slider + zoom + denah ruangan `InteractiveViewer` + tombol WhatsApp pemilik).
  - Form tambah/edit kamar dengan **multi-select fasilitas ber-icon** (27 preset + custom).
  - Pengajuan sewa oleh penghuni (`FormSewaScreen`) dan pengelolaan booking oleh owner (`KelolaBookingScreen`): setujui atomik (anti-double-approve), tolak, dan **Penghuni Keluar / Check-out**.
  - Pengaturan & Info Kos (`PengaturanKosScreen`) termasuk salin Kode Kos.
- **Tagihan & Pembayaran (`lib/features/tagihan/`)**
  - Owner membuat tagihan bulanan & memverifikasi bukti transfer; penghuni mengunggah bukti pembayaran.
- **Keluhan Penghuni (`lib/features/keluhan/`)**
  - Penghuni mengirim keluhan kamar aktif; owner memantau & memperbarui status keluhan.
- **Dashboard & Laporan Keuangan (`lib/features/dashboard/`)**
  - Grafik pemasukan vs pengeluaran per bulan serta pencatatan pengeluaran kos.

## Langkah Setup

1. **Jalankan migrasi SQL di Supabase**
   - Buka **Supabase Dashboard -> SQL Editor**.
   - Jalankan isi file **`supabase/07_kos.sql`**.
   - Catatan: untuk menyetujui pendaftaran kos baru secara manual sebagai admin, ubah kolom `status` pada baris di tabel `kos` dari `'menunggu_verifikasi'` menjadi `'disetujui'`.
2. **Install dependency & jalankan Flutter**
   ```bash
   flutter pub get
   flutter analyze
   flutter test
   flutter run
   ```
