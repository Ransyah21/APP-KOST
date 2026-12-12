import 'package:supabase_flutter/supabase_flutter.dart';
import 'models.dart';

/// Semua akses data modul Dashboard & Laporan ada di sini,
/// jadi halaman UI tidak menyentuh Supabase langsung.
class DashboardRepository {
  DashboardRepository([SupabaseClient? client])
      : _db = client ?? Supabase.instance.client;

  final SupabaseClient _db;

  /// Saat ini app hanya punya satu kost: baris di tabel `pengaturan_kos`.
  /// Kalau tabelnya kosong, dipakai id 1 (sama dengan default di `expenses`).
  Future<String> kostIdSaatIni() async {
    final row =
        await _db.from('pengaturan_kos').select('id').limit(1).maybeSingle();
    return (row?['id'] ?? 1).toString();
  }

  /// 12 baris (Jan-Des): pemasukan vs pengeluaran, dihitung di database.
  Future<List<RingkasanBulan>> ringkasanBulanan(String kostId, int tahun) async {
    final data =
        await _db.rpc('ringkasan_bulanan', params: {'p_tahun': tahun}) as List;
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
        .eq('kost_id', int.parse(kostId))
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
      'kost_id': int.parse(kostId),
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