import 'package:supabase_flutter/supabase_flutter.dart';

/// Status hunian seorang penghuni, dihitung dari tabel `booking`.
enum StatusHunian {
  calon, // belum punya booking yang disetujui
  aktif, // booking `disetujui` (sedang tinggal)
  mantan, // pernah tinggal, booking `selesai`
}

class TenancyService {
  TenancyService._();
  static final instance = TenancyService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<StatusHunian> statusSaya() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return StatusHunian.calon;
    final rows = await _db.from('booking').select('status').eq('user_id', uid);
    final status = (rows as List).map((r) => r['status'] as String?).toSet();
    if (status.contains('disetujui')) return StatusHunian.aktif;
    if (status.contains('selesai')) return StatusHunian.mantan;
    return StatusHunian.calon;
  }

  /// Nomor kamar dari booking aktif (untuk kartu ringkasan).
  Future<String?> nomorKamarAktif() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    final row = await _db
        .from('booking')
        .select('kamar(nomor)')
        .eq('user_id', uid)
        .eq('status', 'disetujui')
        .limit(1)
        .maybeSingle();
    final kamar = row?['kamar'];
    if (kamar is Map) return kamar['nomor'] as String?;
    return null;
  }
}