import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kos_app/features/kamar/models/booking_model.dart';
import 'package:kos_app/features/kamar/models/kamar_model.dart';
import 'package:kos_app/features/kamar/utils/fasilitas_helper.dart';
import 'package:kos_app/features/kamar/utils/wa_helper.dart';
import 'package:kos_app/features/login/core/validators.dart';

void main() {
  group('Validators', () {
    test('username valid dan tidak valid', () {
      expect(Validators.username('budi_01'), isNull);
      expect(Validators.username('ab'), isNotNull);
    });

    test('nomor HP valid dan tidak valid', () {
      expect(Validators.noHp('081234567890'), isNull);
      expect(Validators.noHp('12345'), isNotNull);
    });
  });

  group('Kamar & Booking Models', () {
    test('KamarModel parse fasilitas & fallback foto_url ke foto_urls', () {
      final kamar = KamarModel.fromJson({
        'id': 'k1',
        'nomor': '101',
        'harga': 1500000,
        'fasilitas': 'AC, WiFi, Kasur',
        'foto_url': 'https://example.com/a.jpg',
        'status': 'kosong',
      });
      expect(kamar.fasilitas, ['AC', 'WiFi', 'Kasur']);
      expect(kamar.fotoUrls, ['https://example.com/a.jpg']);
      expect(kamar.isKosong, isTrue);
      expect(kamar.hargaFormatted, 'Rp 1.500.000 / bulan');
    });

    test('BookingModel mendukung status selesai', () {
      final booking = BookingModel.fromJson({
        'id': 'b1',
        'kamar_id': 'k1',
        'nama': 'Budi',
        'no_hp': '081234567890',
        'tanggal_masuk': '2026-11-15',
        'status': 'selesai',
      });
      expect(booking.isSelesai, isTrue);
      expect(booking.statusLabel, 'Selesai');
    });
  });

  group('Helpers', () {
    test('WaHelper normalisasi nomor Indonesia', () {
      expect(WaHelper.normalisasiNomor('0812-3456-7890'), '6281234567890');
      expect(WaHelper.normalisasiNomor('+62 812 3456 7890'), '6281234567890');
    });

    test('FasilitasHelper icon preset dan fallback', () {
      expect(FasilitasHelper.iconUntukFasilitas('ac'), Icons.ac_unit);
      expect(
        FasilitasHelper.iconUntukFasilitas('Fasilitas Tidak Ada'),
        Icons.check_circle_outline,
      );
    });
  });
}
