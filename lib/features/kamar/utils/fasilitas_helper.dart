// lib/features/kamar/utils/fasilitas_helper.dart

import 'package:flutter/material.dart';

class ItemFasilitas {
  final String nama;
  final IconData icon;

  const ItemFasilitas({
    required this.nama,
    required this.icon,
  });
}

class FasilitasHelper {
  /// Daftar preset fasilitas lengkap (minimal 25 item standar kos-kosan Indonesia)
  static const List<ItemFasilitas> daftarPreset = [
    ItemFasilitas(nama: 'AC', icon: Icons.ac_unit),
    ItemFasilitas(nama: 'Kipas Angin', icon: Icons.air),
    ItemFasilitas(nama: 'WiFi', icon: Icons.wifi),
    ItemFasilitas(nama: 'Kamar Mandi Dalam', icon: Icons.bathtub_outlined),
    ItemFasilitas(nama: 'Kamar Mandi Luar', icon: Icons.shower_outlined),
    ItemFasilitas(nama: 'Water Heater', icon: Icons.hot_tub_outlined),
    ItemFasilitas(nama: 'Kasur', icon: Icons.bed_outlined),
    ItemFasilitas(nama: 'Lemari', icon: Icons.door_sliding_outlined),
    ItemFasilitas(nama: 'Meja Belajar', icon: Icons.desk_outlined),
    ItemFasilitas(nama: 'Kursi', icon: Icons.chair_outlined),
    ItemFasilitas(nama: 'TV', icon: Icons.tv),
    ItemFasilitas(nama: 'Kulkas', icon: Icons.kitchen_outlined),
    ItemFasilitas(nama: 'Dapur Bersama', icon: Icons.soup_kitchen_outlined),
    ItemFasilitas(nama: 'Parkir Motor', icon: Icons.two_wheeler_outlined),
    ItemFasilitas(nama: 'Parkir Mobil', icon: Icons.directions_car_outlined),
    ItemFasilitas(nama: 'Listrik Termasuk', icon: Icons.bolt_outlined),
    ItemFasilitas(nama: 'Air Termasuk', icon: Icons.water_drop_outlined),
    ItemFasilitas(nama: 'Jendela', icon: Icons.window_outlined),
    ItemFasilitas(nama: 'Balkon', icon: Icons.balcony_outlined),
    ItemFasilitas(nama: 'CCTV', icon: Icons.videocam_outlined),
    ItemFasilitas(nama: 'Keamanan 24 Jam', icon: Icons.security_outlined),
    ItemFasilitas(nama: 'Mesin Cuci', icon: Icons.local_laundry_service_outlined),
    ItemFasilitas(nama: 'Jemuran', icon: Icons.checkroom_outlined),
    ItemFasilitas(nama: 'Dispenser', icon: Icons.local_drink_outlined),
    ItemFasilitas(nama: 'PC', icon: Icons.computer_outlined),
    ItemFasilitas(nama: 'Cermin', icon: Icons.auto_awesome_mosaic_outlined),
    ItemFasilitas(nama: 'Gorden', icon: Icons.curtains_outlined),
  ];

  /// Mencocokkan nama fasilitas (case-insensitive) ke daftar preset icon.
  /// Jika tidak cocok persis, melakukan pencocokan kata kunci fleksibel.
  /// Jika tetap tidak ditemukan, menggunakan fallback Icons.check_circle_outline.
  static IconData iconUntukFasilitas(String nama) {
    final clean = nama.trim().toLowerCase();

    // 1. Pencocokan langsung (case-insensitive)
    for (final item in daftarPreset) {
      if (item.nama.toLowerCase() == clean) {
        return item.icon;
      }
    }

    // 2. Pencocokan kata kunci fleksibel
    if (clean.contains('ac') || clean.contains('pendingin')) {
      return Icons.ac_unit;
    } else if (clean.contains('kipas') || clean.contains('fan')) {
      return Icons.air;
    } else if (clean.contains('wifi') || clean.contains('internet')) {
      return Icons.wifi;
    } else if (clean.contains('mandi dalam') || clean.contains('km dalam')) {
      return Icons.bathtub_outlined;
    } else if (clean.contains('mandi luar') || clean.contains('km luar') || clean.contains('shower')) {
      return Icons.shower_outlined;
    } else if (clean.contains('water heater') || clean.contains('air hangat') || clean.contains('pemanas')) {
      return Icons.hot_tub_outlined;
    } else if (clean.contains('kasur') || clean.contains('bed') || clean.contains('springbed')) {
      return Icons.bed_outlined;
    } else if (clean.contains('lemari') || clean.contains('wardrobe')) {
      return Icons.door_sliding_outlined;
    } else if (clean.contains('meja')) {
      return Icons.desk_outlined;
    } else if (clean.contains('kursi')) {
      return Icons.chair_outlined;
    } else if (clean.contains('tv') || clean.contains('televisi')) {
      return Icons.tv;
    } else if (clean.contains('kulkas') || clean.contains('lemari es')) {
      return Icons.kitchen_outlined;
    } else if (clean.contains('dapur')) {
      return Icons.soup_kitchen_outlined;
    } else if (clean.contains('motor')) {
      return Icons.two_wheeler_outlined;
    } else if (clean.contains('mobil') || clean.contains('car')) {
      return Icons.directions_car_outlined;
    } else if (clean.contains('listrik')) {
      return Icons.bolt_outlined;
    } else if (clean.contains('air')) {
      return Icons.water_drop_outlined;
    } else if (clean.contains('jendela')) {
      return Icons.window_outlined;
    } else if (clean.contains('balkon')) {
      return Icons.balcony_outlined;
    } else if (clean.contains('cctv')) {
      return Icons.videocam_outlined;
    } else if (clean.contains('keamanan') || clean.contains('satpam') || clean.contains('security')) {
      return Icons.security_outlined;
    } else if (clean.contains('cuci') || clean.contains('laundry')) {
      return Icons.local_laundry_service_outlined;
    } else if (clean.contains('jemur')) {
      return Icons.checkroom_outlined;
    } else if (clean.contains('dispenser') || clean.contains('minum')) {
      return Icons.local_drink_outlined;
    } else if (clean.contains('pc') || clean.contains('komputer') || clean.contains('laptop')) {
      return Icons.computer_outlined;
    } else if (clean.contains('cermin') || clean.contains('kaca')) {
      return Icons.auto_awesome_mosaic_outlined;
    } else if (clean.contains('gorden') || clean.contains('tirai')) {
      return Icons.curtains_outlined;
    }

    // 3. Fallback jika tidak ditemukan
    return Icons.check_circle_outline;
  }
}
