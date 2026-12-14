import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/complaint.dart';

/// Semua akses data modul Keluhan (tabel `complaints`).
class ComplaintService {
  ComplaintService([SupabaseClient? client])
      : _db = client ?? Supabase.instance.client;

  final SupabaseClient _db;

  String get _uid {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Belum login');
    return user.id;
  }

  Future<String?> _myKosId() async {
    final prof = await _db
        .from('profiles')
        .select('kos_id')
        .eq('id', _uid)
        .maybeSingle();
    return prof?['kos_id']?.toString();
  }

  Future<String?> findActiveRoomId() async {
    try {
      final row = await _db
          .from('booking')
          .select('kamar_id')
          .eq('user_id', _uid)
          .eq('status', 'disetujui')
          .limit(1)
          .maybeSingle();
      return row?['kamar_id'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<void> kirimKeluhan({
    required String judul,
    required String isi,
    String? roomId,
  }) async {
    final kosId = await _myKosId();
    await _db.from('complaints').insert({
      'penghuni_id': _uid,
      if (kosId != null) 'kos_id': kosId,
      'room_id': roomId,
      'judul': judul,
      'isi': isi,
      'status': ComplaintStatus.pending.name,
    });
  }

  Future<List<Complaint>> keluhanSaya() => _ambil(penghuniId: _uid);

  Future<List<Complaint>> semuaKeluhan() => _ambil();

  Future<void> ubahStatus(String id, ComplaintStatus status) async {
    final res = await _db
        .from('complaints')
        .update({'status': status.name})
        .eq('id', id)
        .select('id');

    if (res.isEmpty) {
      throw Exception('Status tidak berubah. Pastikan login sebagai owner.');
    }
  }

  Future<List<Complaint>> _ambil({String? penghuniId}) async {
    final kosId = await _myKosId();

    Future<List<Map<String, dynamic>>> query(String kolom) {
      var req = _db.from('complaints').select(kolom);
      if (kosId != null) req = req.eq('kos_id', kosId);
      if (penghuniId != null) req = req.eq('penghuni_id', penghuniId);
      return req.order('created_at', ascending: false);
    }

    List<Map<String, dynamic>> rows;
    try {
      rows = await query('*, users:profiles(nama), rooms:kamar(nomor_kamar:nomor)');
    } on PostgrestException {
      rows = await query('*, users:profiles(nama)');
    }
    return rows.map(Complaint.fromMap).toList();
  }
}
