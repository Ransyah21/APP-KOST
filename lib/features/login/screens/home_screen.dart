import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/user_profile.dart';
import '../navigation/app_menu.dart';
import '../services/auth_service.dart';
import '../services/tenancy_service.dart';

/// Menu utama: sapaan, kartu ringkasan, lalu tombol ke fitur.
/// Daftar tombol diatur di navigation/app_menu.dart.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.profile});

  final UserProfile profile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeData {
  const _HomeData(this.hunian, this.ringkasan);
  final StatusHunian hunian;
  final List<SummaryItemData> ringkasan;
}

class _HomeScreenState extends State<HomeScreen> {
  _HomeData? _data;
  Object? _error;

  bool get _isOwner => widget.profile.role == UserProfile.roleOwner;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final hunian = _isOwner
          ? StatusHunian.aktif
          : await TenancyService.instance.statusSaya();
      final ringkasan = await ringkasanUntuk(widget.profile.role, hunian);
      if (!mounted) return;
      setState(() {
        _data = _HomeData(hunian, ringkasan);
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    }
  }

  Future<void> _cobaLagi() {
    setState(() => _error = null);
    return _muat();
  }

  Future<void> _keluar() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu perlu masuk lagi untuk membuka aplikasi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (yakin == true) await AuthService.instance.logout();
  }

  Future<void> _bukaMenu(MenuItemData item) async {
    final builder = item.builder;
    final profileBuilder = item.profileBuilder;
    if (builder == null && profileBuilder == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fitur ${item.label} belum tersedia.')),
      );
      return;
    }
    final halaman = profileBuilder != null
        ? profileBuilder(context, widget.profile)
        : builder!(context);
    await Navigator.of(context).push(_rute(halaman));
    if (mounted) _muat(); // segarkan angka setelah kembali
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppInfo.name),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: _keluar,
          ),
        ],
      ),
      body: SafeArea(child: _isi(context)),
    );
  }

  Widget _isi(BuildContext context) {
    final data = _data;
    if (data == null) {
      if (_error != null) return _Gagal(onCoba: _cobaLagi);
      return const Center(child: CircularProgressIndicator());
    }

    final tema = Theme.of(context);
    final menu = appMenu
        .where((m) => m.tampilUntuk(widget.profile, data.hunian))
        .toList();

    return RefreshIndicator(
      onRefresh: _muat,
      child: LayoutBuilder(
        builder: (context, box) {
          final kolom = box.maxWidth >= 900 ? 4 : (box.maxWidth >= 600 ? 3 : 2);
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, ${widget.profile.nama}',
                        style: tema.textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Masuk sebagai ${widget.profile.labelRole}',
                        style: tema.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 20),
                      if (data.ringkasan.isNotEmpty)
                        _Muncul(
                          index: 0,
                          child: _KartuRingkasan(items: data.ringkasan),
                        )
                      else if (data.hunian == StatusHunian.calon && !_isOwner)
                        const _Muncul(index: 0, child: _BannerCalon()),
                      const SizedBox(height: 20),
                      GridView.count(
                        crossAxisCount: kolom,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.25,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          for (var i = 0; i < menu.length; i++)
                            _Muncul(
                              key: ValueKey(menu[i].label),
                              index: i + 1,
                              child: _TombolMenu(
                                item: menu[i],
                                onTap: () => _bukaMenu(menu[i]),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Transisi pindah halaman: fade + geser sedikit.
Route<void> _rute(Widget halaman) {
  return PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 300),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, animation, secondaryAnimation) => halaman,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final kurva =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: kurva,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.05, 0),
            end: Offset.zero,
          ).animate(kurva),
          child: child,
        ),
      );
    },
  );
}

/// Muncul bergantian: fade + naik sedikit, tertunda sesuai urutan.
class _Muncul extends StatefulWidget {
  const _Muncul({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_Muncul> createState() => _MunculState();
}

class _MunculState extends State<_Muncul> {
  bool _tampil = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: 60 * widget.index), () {
      if (mounted) setState(() => _tampil = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      offset: _tampil ? Offset.zero : const Offset(0, 0.12),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: _tampil ? 1 : 0,
        duration: const Duration(milliseconds: 400),
        child: widget.child,
      ),
    );
  }
}

class _KartuRingkasan extends StatelessWidget {
  const _KartuRingkasan({required this.items});

  final List<SummaryItemData> items;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card.filled(
      color: tema.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: IntrinsicHeight(
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const VerticalDivider(width: 1),
                Expanded(child: _KolomRingkasan(data: items[i])),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _KolomRingkasan extends StatelessWidget {
  const _KolomRingkasan({required this.data});

  final SummaryItemData data;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(scale: anim, child: child),
            ),
            child: Text(
              data.value,
              key: ValueKey(data.value),
              style: tema.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.label,
            textAlign: TextAlign.center,
            style: tema.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _BannerCalon extends StatelessWidget {
  const _BannerCalon();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card.filled(
      color: tema.colorScheme.secondaryContainer,
      child: const ListTile(
        leading: Icon(Icons.info_outline),
        title: Text('Kamu belum jadi penghuni'),
        subtitle: Text(
          'Pilih kamar di menu Kamar & Booking, lalu ajukan booking. '
          'Tagihan dan Keluhan terbuka setelah booking disetujui.',
        ),
      ),
    );
  }
}

class _TombolMenu extends StatefulWidget {
  const _TombolMenu({required this.item, required this.onTap});

  final MenuItemData item;
  final VoidCallback onTap;

  @override
  State<_TombolMenu> createState() => _TombolMenuState();
}

class _TombolMenuState extends State<_TombolMenu> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedScale(
        scale: _hover ? 1.03 : 1,
        duration: const Duration(milliseconds: 150),
        child: Card.outlined(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    backgroundColor: tema.colorScheme.primaryContainer,
                    foregroundColor: tema.colorScheme.onPrimaryContainer,
                    child: Icon(widget.item.icon),
                  ),
                  Text(
                    widget.item.label,
                    style: tema.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Gagal extends StatelessWidget {
  const _Gagal({required this.onCoba});

  final VoidCallback onCoba;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40),
            const SizedBox(height: 12),
            const Text('Data beranda tidak bisa dimuat.'),
            const SizedBox(height: 16),
            FilledButton(onPressed: onCoba, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}