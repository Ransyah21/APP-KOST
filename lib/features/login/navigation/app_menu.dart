import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../dashboard/dashboard_page.dart';
import '../../kamar/screens/daftar_kamar_screen.dart';
import '../../keluhan/screens/keluhan_entry_page.dart';
import '../../tagihan/data/supabase_tagihan_repository.dart';
import '../../tagihan/pages/tagihan_list_page.dart';
import '../models/user_profile.dart';
import '../services/tenancy_service.dart';

const Set<StatusHunian> _semuaHunian = {
  StatusHunian.calon,
  StatusHunian.aktif,
  StatusHunian.mantan,
};

/// Satu tombol di menu utama.
class MenuItemData {
  const MenuItemData({
    required this.label,
    required this.icon,
    required this.roles,
    this.hunian = _semuaHunian,
    this.builder,
    this.profileBuilder,
  });

  final String label;
  final IconData icon;

  /// Role yang boleh melihat tombol ini.
  final Set<String> roles;

  /// Khusus penghuni: status hunian yang boleh melihat tombol ini.
  /// (Owner tidak terpengaruh.)
  final Set<StatusHunian> hunian;

  /// Layar tujuan. Biarkan null sampai fiturnya jadi.
  final WidgetBuilder? builder;

  /// Seperti [builder], tapi menerima profil user yang login.
  final Widget Function(BuildContext context, UserProfile profile)?
      profileBuilder;

  bool tampilUntuk(UserProfile profile, StatusHunian status) {
    if (!roles.contains(profile.role)) return false;
    if (profile.role == UserProfile.roleOwner) return true;
    return hunian.contains(status);
  }
}

const Set<String> _semuaRole = {
  UserProfile.roleOwner,
  UserProfile.rolePenghuni,
};

/// ============================================================
/// DAFTAR MENU UTAMA
/// - Menambah tombol baru: tambah satu MenuItemData di bawah.
/// - `hunian`: batasi tombol untuk calon / aktif / mantan penghuni.
/// ============================================================
final List<MenuItemData> appMenu = [
  MenuItemData(
    label: 'Kamar & Booking',
    icon: Icons.meeting_room_outlined,
    roles: _semuaRole,
    builder: (_) => const DaftarKamarScreen(),
  ),
  MenuItemData(
    label: 'Tagihan',
    icon: Icons.receipt_long_outlined,
    roles: _semuaRole,
    hunian: {StatusHunian.aktif, StatusHunian.mantan},
    profileBuilder: (_, profile) => TagihanListPage(
      // Penghuni hanya melihat tagihannya sendiri: dijaga RLS di database.
      repo: SupabaseTagihanRepository(Supabase.instance.client),
      isOwner: profile.role == UserProfile.roleOwner,
    ),
  ),
  MenuItemData(
    label: 'Keluhan',
    icon: Icons.report_problem_outlined,
    roles: _semuaRole,
    hunian: {StatusHunian.aktif},
    profileBuilder: (_, profile) => KeluhanEntryPage(role: profile.role),
  ),
  MenuItemData(
    label: 'Dashboard & Laporan',
    icon: Icons.bar_chart_outlined,
    roles: {UserProfile.roleOwner},
    builder: (_) => const DashboardPage(),
  ),
];

/// Satu kolom di kartu ringkasan menu utama.
class SummaryItemData {
  const SummaryItemData(this.label, [this.value = '-']);
  final String label;
  final String value;
}

Future<String> _angka(Future<dynamic> query) async {
  try {
    final rows = (await query) as List;
    return '${rows.length}';
  } catch (_) {
    return '-';
  }
}

/// Isi kartu ringkasan dari Supabase. Kalau satu query gagal, tampil '-'.
Future<List<SummaryItemData>> ringkasanUntuk(
    String role, StatusHunian hunian) async {
  final db = Supabase.instance.client;

  if (role == UserProfile.roleOwner) {
    final hasil = await Future.wait([
      _angka(db.from('booking').select('id').eq('status', 'disetujui')),
      _angka(db.from('bills').select('id').neq('status', 'lunas')),
      _angka(db.from('complaints').select('id').eq('status', 'pending')),
    ]);
    return [
      SummaryItemData('Kamar terisi', hasil[0]),
      SummaryItemData('Tagihan belum lunas', hasil[1]),
      SummaryItemData('Keluhan baru', hasil[2]),
    ];
  }

  final uid = db.auth.currentUser?.id;
  if (uid == null || hunian == StatusHunian.calon) return const [];

  final tagihan = _angka(db
      .from('bills')
      .select('id, booking!inner(user_id)')
      .eq('booking.user_id', uid)
      .neq('status', 'lunas'));

  if (hunian == StatusHunian.mantan) {
    return [SummaryItemData('Tagihan belum lunas', await tagihan)];
  }

  final keluhan = _angka(db
      .from('complaints')
      .select('id')
      .eq('penghuni_id', uid)
      .neq('status', 'selesai'));
  var kamar = '-';
  try {
    kamar = await TenancyService.instance.nomorKamarAktif() ?? '-';
  } catch (_) {}

  return [
    SummaryItemData('Kamar saya', kamar),
    SummaryItemData('Tagihan belum lunas', await tagihan),
    SummaryItemData('Keluhan aktif', await keluhan),
  ];
}