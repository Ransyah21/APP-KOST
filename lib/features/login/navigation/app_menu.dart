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
  final Set<String> roles;
  final Set<StatusHunian> hunian;
  final WidgetBuilder? builder;
  final Widget Function(BuildContext context, UserProfile profile)? profileBuilder;

  bool tampilUntuk(UserProfile profile, StatusHunian status) {
    if (!roles.contains(profile.role)) return false;
    if (profile.isOwner) return true;
    return hunian.contains(status);
  }
}

const Set<String> _semuaRole = {
  UserProfile.roleOwner,
  UserProfile.rolePenghuni,
};

/// Daftar menu utama (semua fitur terhubung dengan role & kos_id pengguna).
final List<MenuItemData> appMenu = [
  MenuItemData(
    label: 'Kamar & Sewa',
    icon: Icons.meeting_room_outlined,
    roles: _semuaRole,
    hunian: {StatusHunian.calon, StatusHunian.mantan},
    profileBuilder: (_, profile) => DaftarKamarScreen(
      initialIsOwner: profile.isOwner,
      kosId: profile.kosId,
    ),
  ),
  MenuItemData(
    label: 'Tagihan',
    icon: Icons.receipt_long_outlined,
    roles: _semuaRole,
    hunian: {StatusHunian.aktif, StatusHunian.mantan},
    profileBuilder: (_, profile) => TagihanListPage(
      repo: SupabaseTagihanRepository(Supabase.instance.client),
      isOwner: profile.isOwner,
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
    label: 'Keuangan',
    icon: Icons.bar_chart_outlined,
    roles: {UserProfile.roleOwner},
    profileBuilder: (_, profile) => DashboardPage(kostId: profile.kosId),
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

/// Isi kartu ringkasan dinamis dari Supabase sesuai role & kos_id user.
Future<List<SummaryItemData>> ringkasanUntuk(
  UserProfile profile,
  StatusHunian hunian,
) async {
  final db = Supabase.instance.client;
  final kosId = profile.kosId;

  if (profile.isOwner) {
    final kamarTerisiQ = kosId != null
        ? db.from('kamar').select('id').eq('kos_id', kosId).eq('status', 'terisi')
        : db.from('kamar').select('id').eq('status', 'terisi');

    final bookingPendingQ = kosId != null
        ? db.from('booking').select('id').eq('kos_id', kosId).eq('status', 'pending')
        : db.from('booking').select('id').eq('status', 'pending');

    final tagihanBelumQ = kosId != null
        ? db
            .from('bills')
            .select('id, booking!inner(kos_id)')
            .eq('booking.kos_id', kosId)
            .neq('status', 'lunas')
        : db.from('bills').select('id').neq('status', 'lunas');

    final keluhanBaruQ = kosId != null
        ? db.from('complaints').select('id').eq('kos_id', kosId).eq('status', 'pending')
        : db.from('complaints').select('id').eq('status', 'pending');

    final hasil = await Future.wait([
      _angka(kamarTerisiQ),
      _angka(bookingPendingQ),
      _angka(tagihanBelumQ),
      _angka(keluhanBaruQ),
    ]);

    return [
      SummaryItemData('Kamar terisi', hasil[0]),
      SummaryItemData('Booking baru', hasil[1]),
      SummaryItemData('Tagihan aktif', hasil[2]),
      SummaryItemData('Keluhan baru', hasil[3]),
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
