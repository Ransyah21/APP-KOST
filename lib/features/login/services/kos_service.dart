import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/kos_model.dart';

/// Layanan untuk bergabung ke kos (via kode) atau mendaftarkan kos baru (pemilik).
class KosService {
  KosService._();
  static final KosService instance = KosService._();

  SupabaseClient get _db => Supabase.instance.client;

  /// Ambil data kos berdasarkan ID.
  Future<KosModel?> ambilKos(String kosId) async {
    final row =
        await _db.from('kos').select().eq('id', kosId).maybeSingle();
    if (row == null) return null;
    return KosModel.fromMap(row);
  }

  /// Ambil data kos milik user yang sedang login (dari `profiles.kos_id`).
  Future<KosModel?> ambilKosSaya() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;

    final prof = await _db
        .from('profiles')
        .select('kos_id')
        .eq('id', uid)
        .maybeSingle();
    final kosId = prof?['kos_id']?.toString();
    if (kosId == null || kosId.isEmpty) return null;

    return ambilKos(kosId);
  }

  /// Calon penghuni bergabung ke kos menggunakan Kode Kos (misal: KOS-0001).
  Future<KosModel> gabungKos(String kode) async {
    final res = await _db.rpc('gabung_kos', params: {
      'p_kode': kode.trim().toUpperCase(),
    });
    return KosModel.fromMap(Map<String, dynamic>.from(res as Map));
  }

  /// Upload foto tampak depan kos untuk verifikasi admin (kompatibel web & mobile).
  Future<String> uploadFotoDepanKos({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final uid = _db.auth.currentUser?.id ?? 'anon';
    final cleanName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final path =
        'kos_depan/${uid}_${DateTime.now().millisecondsSinceEpoch}_$cleanName';

    await _db.storage.from('foto-kamar').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );

    return _db.storage.from('foto-kamar').getPublicUrl(path);
  }

  /// Pemilik baru mendaftarkan kos (atau mengajukan ulang jika sebelumnya ditolak).
  Future<KosModel> buatKos({
    required String nama,
    required String namaOwner,
    required String noWa,
    required String alamat,
    String? patokan,
    String? linkMaps,
    Uint8List? fotoDepanBytes,
    String? fotoDepanFileName,
    String? existingFotoDepanUrl,
    String? bank,
    String? noRekening,
    String? atasNama,
  }) async {
    String? fotoUrl = existingFotoDepanUrl;
    if (fotoDepanBytes != null) {
      fotoUrl = await uploadFotoDepanKos(
        bytes: fotoDepanBytes,
        fileName: fotoDepanFileName ?? 'depan_kos.jpg',
      );
    }

    final res = await _db.rpc('buat_kos', params: {
      'p_nama': nama.trim(),
      'p_nama_owner': namaOwner.trim(),
      'p_no_wa': noWa.trim(),
      'p_alamat': alamat.trim(),
      'p_patokan': patokan?.trim(),
      'p_link_maps': linkMaps?.trim(),
      'p_foto_depan_url': fotoUrl,
      'p_bank': bank?.trim(),
      'p_no_rekening': noRekening?.trim(),
      'p_atas_nama': atasNama?.trim(),
    });

    return KosModel.fromMap(Map<String, dynamic>.from(res as Map));
  }

  /// Keluar dari kos saat masih berstatus calon penghuni (untuk ganti kode kos).
  Future<void> keluarKos() async {
    await _db.rpc('keluar_kos');
  }
}
