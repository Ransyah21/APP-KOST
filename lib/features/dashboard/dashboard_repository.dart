import 'package:supabase_flutter/supabase_flutter.dart';
import 'models.dart';

/// Semua akses data modul Dashboard & Laporan ada di sini,
/// jadi halaman UI tidak menyentuh Supabase langsung.
class DashboardRepository {
  DashboardRepository([SupabaseClient? client])
      : _db = client ?? Supabase.instance.client;

  final SupabaseClient _db;

  /// Mengambil ID kos aktif milik user yang sedang login.
  Future<String> kostIdSaatIni() async {
    final uid = _db.auth.currentUser?.id;
    if (uid != null) {
      final prof = await _db
          .from('profiles')
          .select('kos_id')
          .eq('id', uid)
          .maybeSingle();
      final kosId = prof?['kos_id']?.toString();
      if (kosId != null && kosId.isNotEmpty) return kosId;

      final kosRow = await _db
          .from('kos')
          .select('id')
          .eq('owner_id', uid)
          .limit(1)
          .maybeSingle();
      if (kosRow != null && kosRow['id'] != null) {
        return kosRow['id'].toString();
      }
    }
    throw Exception('Data kos tidak ditemukan untuk akun ini.');
  }

  /// 12 baris (Jan-Des): pemasukan vs pengeluaran, dihitung di database.
  Future<List<RingkasanBulan>> ringkasanBulanan(String kostId, int tahun) async {
    final data = await _db.rpc('ringkasan_bulanan', params: {
      'p_kos_id': kostId,
      'p_tahun': tahun,
    }) as List;
    return data
        .map((e) => RingkasanBulan.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Expense>> daftarPengeluaran(
    String kostId, {
    required DateTime dari,
    required DateTime sampai,
  }) async {
    String d(DateTime x) => x.toIso8601String().substring(0, 10);
    final data = await _db
        .from('expenses')
        .select()
        .eq('kos_id', kostId)
        .gte('tanggal', d(dari))
        .lte('tanggal', d(sampai))
        .order('tanggal', ascending: false);
    return data.map<Expense>(Expense.fromMap).toList();
  }

  Future<void> tambahPengeluaran({
    required String kostId,
    required String kategori,
    required double jumlah,
    required DateTime tanggal,
    String? deskripsi,
  }) async {
    await _db.from('expenses').insert({
      'kos_id': kostId,
      'kategori': kategori,
      'deskripsi': deskripsi,
      'jumlah': jumlah,
      'tanggal': tanggal.toIso8601String().substring(0, 10),
    });
  }

  Future<void> hapusPengeluaran(String id) async {
    await _db.from('expenses').delete().eq('id', id);
  }
}
