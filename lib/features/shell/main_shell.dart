import 'package:flutter/material.dart';
import '../login/navigation/app_menu.dart';
import '../ui/profil_page.dart';
import '../ui/tema.dart';
import '../login/models/kos_model.dart';
import '../login/models/user_profile.dart';
import '../login/screens/home_screen.dart';

/// Kerangka utama setelah login & verifikasi kos.
/// - Owner    : menu bawah (Beranda, Dashboard Keuangan)
/// - Penghuni : langsung HomeScreen
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.profile,
    this.kos,
    this.onRefreshGate,
  });

  final UserProfile profile;
  final KosModel? kos;
  final VoidCallback? onRefreshGate;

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
  final _halaman = PageController();

  void _buka(int n) => _halaman.animateToPage(n,
      duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);

  @override
  void dispose() {
    _halaman.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final tabs = [
      _Tab('Beranda', Icons.home_outlined,
          HomeScreen(
              profile: p,
              kos: widget.kos,
              onRefreshGate: widget.onRefreshGate,
              onProfil: () => _buka(p.isOwner ? 4 : 1))),
      if (p.isOwner)
        for (final m in appMenu.where((m) => m.label != 'Keuangan'))
          _Tab(m.label.split(' ').first, m.icon,
              Builder(builder: (c) => m.profileBuilder!(c, p))),
      _Tab('Profil', Icons.person_outline, ProfilPage(profile: p, kos: widget.kos)),
    ];
    return Scaffold(
      body: PageView(
        controller: _halaman,
        onPageChanged: (n) => setState(() => _i = n),
        children: [for (final t in tabs) t.page],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: gelap, borderRadius: BorderRadius.circular(40)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (var n = 0; n < tabs.length; n++)
                Semantics(
                  button: true,
                  label: tabs[n].label,
                  child: GestureDetector(
                    onTap: () => _buka(n),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutBack,
                      padding: EdgeInsets.symmetric(
                          horizontal: n == _i ? 16 : 10, vertical: 12),
                      decoration: BoxDecoration(
                        color: n == _i ? Colors.white : Colors.white10,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(tabs[n].icon, color: n == _i ? gelap : Colors.white),
                        AnimatedSize(
                          duration: const Duration(milliseconds: 250),
                          child: n == _i
                              ? Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: Text(tabs[n].label,
                                      style: const TextStyle(fontSize: 12, color: gelap)),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ]),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
