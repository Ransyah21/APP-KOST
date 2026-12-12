import 'package:flutter/material.dart';

import '../dashboard/dashboard_page.dart';
import '../login/models/user_profile.dart';
import '../login/screens/home_screen.dart';

/// Kerangka utama setelah login. Menu ditentukan oleh role.
/// - Owner    : menu bawah (Dashboard, Beranda, ...)
/// - Penghuni : langsung HomeScreen seperti sebelumnya
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.profile});
  final UserProfile profile;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _Tab {
  const _Tab(this.label, this.icon, this.page);
  final String label;
  final IconData icon;
  final Widget page;
}

class _MainShellState extends State<MainShell> {
  int _i = 0;

  // Sesuaikan dengan nilai kolom profiles.role di database kamu.
  bool get _isOwner =>
      const ['owner', 'admin', 'pemilik'].contains(widget.profile.role.toLowerCase());

  List<_Tab> get _tabs => [
        _Tab('Dashboard', Icons.dashboard_outlined, const DashboardPage()),
        _Tab('Beranda', Icons.home_outlined, HomeScreen(profile: widget.profile)),
        // Tambahkan halaman lain di sini, contoh:
        // _Tab('Tagihan', Icons.receipt_long_outlined, const TagihanPage()),
        // _Tab('Keluhan', Icons.report_problem_outlined, const KeluhanPage()),
      ];

  @override
  Widget build(BuildContext context) {
    // Non-owner: tidak boleh melihat dashboard keuangan.
    if (!_isOwner) return HomeScreen(profile: widget.profile);

    final tabs = _tabs;
    return Scaffold(
      body: IndexedStack(index: _i, children: [for (final t in tabs) t.page]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (v) => setState(() => _i = v),
        destinations: [
          for (final t in tabs)
            NavigationDestination(icon: Icon(t.icon), label: t.label),
        ],
      ),
    );
  }
}