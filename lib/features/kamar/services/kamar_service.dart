// lib/features/kamar/services/kamar_service.dart

import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/booking_model.dart';
import '../models/kamar_model.dart';
import '../models/pengaturan_model.dart';

class KamarService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Mengambil kos_id aktif milik pengguna dari tabel `profiles`.
  Future<String?> _resolveKosId([String? explicitKosId]) async {
    if (explicitKosId != null && explicitKosId.isNotEmpty) {
      return explicitKosId;
    }
    final uid = _supabase.auth.currentUser?.id;
    if (uid == null) return null;

    final prof = await _supabase
        .from('profiles')
        .select('kos_id')
        .eq('id', uid)
        .maybeSingle();
    return prof?['kos_id']?.toString();
  }

  // ==========================================
  // BAGIAN 1: MANAJEMEN KAMAR (CRUD & FETCH)
  // ==========================================

  Future<List<KamarModel>> getDaftarKamar({
    String? statusFilter,
    String? kosId,
  }) async {
    try {
      final resolvedKosId = await _resolveKosId(kosId);
      var query = _supabase.from('kamar').select();

      if (resolvedKosId != null) {
        query = query.eq('kos_id', resolvedKosId);
      }

      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          statusFilter.toLowerCase() != 'semua') {
        query = query.eq('status', statusFilter.toLowerCase());
      }

      final response = await query.order('nomor', ascending: true);
      final List<dynamic> data = response as List<dynamic>;
      return data
          .map((json) => KamarModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Gagal memuat daftar kamar: $e');
    }
  }

  Stream<List<KamarModel>> streamDaftarKamar() {
    return _supabase
        .from('kamar')
        .stream(primaryKey: ['id'])
        .order('nomor', ascending: true)
        .map((data) => data.map((json) => KamarModel.fromJson(json)).toList());
  }

  Future<KamarModel?> getDetailKamar(String id) async {
    try {
      final response = await _supabase
          .from('kamar')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (response == null) return null;
      return KamarModel.fromJson(response);
    } catch (e) {
      throw Exception('Gagal memuat detail kamar: $e');
    }
  }

  Future<String> uploadFotoKamar({
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    try {
      final cleanName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final path = 'kamar_${DateTime.now().millisecondsSinceEpoch}_$cleanName';

      await _supabase.storage.from('foto-kamar').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: contentType ?? 'image/jpeg',
              upsert: true,
            ),
          );

      return _supabase.storage.from('foto-kamar').getPublicUrl(path);
    } catch (e) {
      throw Exception('Gagal upload foto kamar: $e');
    }
  }

  Future<List<String>> uploadBanyakFotoKamar({
    required List<Uint8List> listBytes,
    required List<String> listFileNames,
  }) async {
    try {
      final List<String> uploadedUrls = [];
      for (int i = 0; i < listBytes.length; i++) {
        final bytes = listBytes[i];
        final name = i < listFileNames.length ? listFileNames[i] : 'foto_$i.jpg';
        final url = await uploadFotoKamar(bytes: bytes, fileName: name);
        uploadedUrls.add(url);
      }
      return uploadedUrls;
    } catch (e) {
      throw Exception('Gagal upload banyak foto kamar: $e');
    }
  }

  Future<String> uploadDenahKamar({
    required Uint8List bytes,
    required String fileName,
  }) async {
    try {
      final cleanName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final path = 'denah_${DateTime.now().millisecondsSinceEpoch}_$cleanName';

      await _supabase.storage.from('foto-kamar').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );

      return _supabase.storage.from('foto-kamar').getPublicUrl(path);
    } catch (e) {
      throw Exception('Gagal upload denah ruangan: $e');
    }
  }

  Future<KamarModel> tambahKamar({
    required String nomor,
    required int harga,
    String? deskripsi,
    List<String> fasilitas = const [],
    List<String> fotoUrls = const [],
    String? denahUrl,
    String status = 'kosong',
    String? kosId,
  }) async {
    try {
      final resolvedKosId = await _resolveKosId(kosId);
      final String? fotoSampul = fotoUrls.isNotEmpty ? fotoUrls.first : null;

      final payload = {
        if (resolvedKosId != null) 'kos_id': resolvedKosId,
        'nomor': nomor.trim(),
        'harga': harga,
        'deskripsi': deskripsi?.trim(),
        'fasilitas': fasilitas.join(', '),
        'foto_url': fotoSampul,
        'foto_urls': fotoUrls,
        'denah_url': denahUrl,
        'status': status.toLowerCase(),
      };

      final response = await _supabase
          .from('kamar')
          .insert(payload)
          .select()
          .single();

      return KamarModel.fromJson(response);
    } catch (e) {
      throw Exception('Gagal menambah kamar baru: $e');
    }
  }

  Future<KamarModel> updateKamar({
    required String id,
    required String nomor,
    required int harga,
    String? deskripsi,
    List<String> fasilitas = const [],
    List<String> fotoUrls = const [],
    String? denahUrl,
    required String status,
  }) async {
    try {
      final String? fotoSampul = fotoUrls.isNotEmpty ? fotoUrls.first : null;

      final payload = {
        'nomor': nomor.trim(),
        'harga': harga,
        'deskripsi': deskripsi?.trim(),
        'fasilitas': fasilitas.join(', '),
        'foto_url': fotoSampul,
        'foto_urls': fotoUrls,
        'denah_url': denahUrl,
        'status': status.toLowerCase(),
      };

      final response = await _supabase
          .from('kamar')
          .update(payload)
          .eq('id', id)
          .select()
          .single();

      return KamarModel.fromJson(response);
    } catch (e) {
      throw Exception('Gagal memperbarui kamar: $e');
    }
  }

  Future<void> hapusKamar(String id) async {
    try {
      await _supabase.from('kamar').delete().eq('id', id);
    } catch (e) {
      throw Exception('Gagal menghapus kamar: $e');
    }
  }

  // ==========================================
  // BAGIAN 2: MANAJEMEN BOOKING SEWA
  // ==========================================

  Future<BookingModel> ajukanSewa({
    required String kamarId,
    String? userId,
    String? kosId,
    required String nama,
    required String noHp,
    required DateTime tanggalMasuk,
  }) async {
    try {
      final resolvedUserId = userId ?? _supabase.auth.currentUser?.id;
      String? resolvedKosId = await _resolveKosId(kosId);

      if (resolvedKosId == null) {
        final kamarRow = await _supabase
            .from('kamar')
            .select('kos_id')
            .eq('id', kamarId)
            .maybeSingle();
        resolvedKosId = kamarRow?['kos_id']?.toString();
      }

      final payload = {
        'kamar_id': kamarId,
        if (resolvedKosId != null) 'kos_id': resolvedKosId,
        'user_id': resolvedUserId,
        'nama': nama.trim(),
        'no_hp': noHp.trim(),
        'tanggal_masuk': tanggalMasuk.toIso8601String().split('T').first,
        'status': 'pending',
      };

      final response = await _supabase
          .from('booking')
          .insert(payload)
          .select('*, kamar(nomor)')
          .single();

      return BookingModel.fromJson(response);
    } catch (e) {
      throw Exception('Gagal mengajukan sewa kamar: $e');
    }
  }

  Future<List<BookingModel>> getDaftarBooking({
    String? statusFilter,
    String? kosId,
  }) async {
    try {
      final resolvedKosId = await _resolveKosId(kosId);
      var query = _supabase.from('booking').select('*, kamar(nomor)');

      if (resolvedKosId != null) {
        query = query.eq('kos_id', resolvedKosId);
      }

      if (statusFilter != null &&
          statusFilter.isNotEmpty &&
          statusFilter.toLowerCase() != 'semua') {
        query = query.eq('status', statusFilter.toLowerCase());
      }

      final response = await query.order('created_at', ascending: false);
      final List<dynamic> data = response as List<dynamic>;
      return data
          .map((json) => BookingModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Gagal memuat daftar booking: $e');
    }
  }

  /// Menyetujui booking secara atomik lewat RPC `setujui_booking`:
  /// - Cek kamar masih 'kosong' (cegah double approve)
  /// - Ubah status booking -> 'disetujui', kamar -> 'terisi'
  /// - Tolak otomatis booking 'pending' lain di kamar yang sama
  Future<void> setujuiBooking({
    required String bookingId,
    String? kamarId,
  }) async {
    try {
      await _supabase.rpc('setujui_booking', params: {
        'p_booking_id': bookingId,
      });
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Gagal menyetujui booking: $e');
    }
  }

  Future<void> tolakBooking({required String bookingId}) async {
    try {
      await _supabase
          .from('booking')
          .update({'status': 'ditolak'})
          .eq('id', bookingId);
    } catch (e) {
      throw Exception('Gagal menolak booking: $e');
    }
  }

  /// Check-out penghuni lewat RPC `checkout_booking`:
  /// - Memastikan tidak ada tagihan belum lunas
  /// - Ubah booking -> 'selesai' & kamar -> 'kosong'
  Future<void> checkoutBooking({required String bookingId}) async {
    try {
      await _supabase.rpc('checkout_booking', params: {
        'p_booking_id': bookingId,
      });
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Gagal memproses check-out penghuni: $e');
    }
  }

  /// Memindahkan kamar penghuni aktif secara atomik lewat RPC `pindah_kamar`:
  /// - Kamar lama -> 'kosong', kamar baru -> 'terisi'
  /// - Menolak pending lain di kamar baru
  Future<void> pindahKamar({
    required String bookingId,
    required String kamarBaruId,
  }) async {
    try {
      await _supabase.rpc('pindah_kamar', params: {
        'p_booking_id': bookingId,
        'p_kamar_baru_id': kamarBaruId,
      });
    } on PostgrestException catch (e) {
      throw Exception(e.message);
    } catch (e) {
      throw Exception('Gagal memindahkan kamar penghuni: $e');
    }
  }

  /// Mengecek apakah user yang login saat ini sudah punya booking 'disetujui'.
  Future<bool> hasActiveBookingSaya() async {
    try {
      final uid = _supabase.auth.currentUser?.id;
      if (uid == null) return false;
      final row = await _supabase
          .from('booking')
          .select('id')
          .eq('user_id', uid)
          .eq('status', 'disetujui')
          .limit(1)
          .maybeSingle();
      return row != null;
    } catch (_) {
      return false;
    }
  }

  // ==========================================
  // BAGIAN 3: PENGATURAN & INFO KOS (TABEL `kos`)
  // ==========================================

  Future<PengaturanKos?> getPengaturanKos({String? kosId}) async {
    try {
      final resolvedKosId = await _resolveKosId(kosId);
      if (resolvedKosId != null) {
        final row = await _supabase
            .from('kos')
            .select()
            .eq('id', resolvedKosId)
            .maybeSingle();
        if (row != null) {
          return PengaturanKos.fromJson(row);
        }
      }

      final response = await _supabase
          .from('pengaturan_kos')
          .select()
          .eq('id', 1)
          .maybeSingle();
      if (response == null) return null;
      return PengaturanKos.fromJson(response);
    } catch (e) {
      throw Exception('Gagal memuat info kos: $e');
    }
  }

  Future<PengaturanKos> simpanPengaturanKos({
    int id = 1,
    String? kosId,
    String? namaKos,
    String? namaOwner,
    String? noWa,
    String? alamat,
    String? patokan,
    String? linkMaps,
    String? bank,
    String? noRekening,
    String? atasNama,
  }) async {
    try {
      String? bersih(String? v) {
        final t = v?.trim();
        return (t == null || t.isEmpty) ? null : t;
      }

      final resolvedKosId = await _resolveKosId(kosId);
      if (resolvedKosId != null) {
        final response = await _supabase
            .from('kos')
            .update({
              if (bersih(namaKos) != null) 'nama': bersih(namaKos),
              'nama_owner': bersih(namaOwner),
              'no_wa': bersih(noWa),
              'alamat': bersih(alamat),
              'patokan': bersih(patokan),
              'link_maps': bersih(linkMaps),
              'bank': bersih(bank),
              'no_rekening': bersih(noRekening),
              'atas_nama': bersih(atasNama),
            })
            .eq('id', resolvedKosId)
            .select()
            .single();

        return PengaturanKos.fromJson(response);
      }

      final response = await _supabase
          .from('pengaturan_kos')
          .upsert({
            'id': id,
            'nama_kos': bersih(namaKos),
            'nama_owner': bersih(namaOwner),
            'no_wa': bersih(noWa),
            'alamat': bersih(alamat),
            'patokan': bersih(patokan),
            'bank': bersih(bank),
            'no_rekening': bersih(noRekening),
            'atas_nama': bersih(atasNama),
          })
          .select()
          .single();

      return PengaturanKos.fromJson(response);
    } catch (e) {
      throw Exception('Gagal menyimpan pengaturan kos: $e');
    }
  }
}
