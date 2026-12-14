import '../../ui/beranda_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../kamar/screens/pengaturan_kos_screen.dart';
import '../../kamar/utils/wa_helper.dart';
import '../core/app_theme.dart';
import '../models/kos_model.dart';
import '../models/user_profile.dart';
import '../navigation/app_menu.dart';
import '../services/auth_service.dart';
import '../services/kos_service.dart';
import '../services/tenancy_service.dart';

/// Menu utama: sapaan, kartu info/kode kos, ringkasan dinamis, lalu tombol ke fitur.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.profile,
    this.kos,
    this.onRefreshGate,
    this.onProfil,
  });

  final UserProfile profile;
  final KosModel? kos;
  final VoidCallback? onRefreshGate;
  final VoidCallback? onProfil;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeData {
  const _HomeData(this.hunian, this.ringkasan, this.kos);
  final StatusHunian hunian;
  final List<SummaryItemData> ringkasan;
  final KosModel? kos;
}

class _HomeScreenState extends State<HomeScreen> {
  _HomeData? _data;
  Object? _error;

  bool get _isOwner => widget.profile.isOwner;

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
      final results = await Future.wait([
        ringkasanUntuk(widget.profile, hunian),
        if (widget.profile.kosId != null)
          KosService.instance.ambilKos(widget.profile.kosId!)
        else
          Future<KosModel?>.value(widget.kos),
      ]);
      if (!mounted) return;
      setState(() {
        _data = _HomeData(
          hunian,
          results[0] as List<SummaryItemData>,
          (results[1] as KosModel?) ?? widget.kos,
        );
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

  Future<void> _gantiKos() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ganti Kode Kos?'),
        content: const Text(
          'Kamu akan kembali ke halaman input kode kos untuk memilih kos lain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    try {
      await KosService.instance.keluarKos();
      widget.onRefreshGate?.call();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AuthService.pesanError(e))),
      );
    }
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
    if (mounted) _muat();
  }

  Future<void> _bukaPengaturanKos() async {
    final changed = await Navigator.of(context).push<bool>(
      _rute<bool>(PengaturanKosScreen(kosId: widget.profile.kosId)),
    );
    if (changed == true && mounted) {
      _muat();
    }
  }

  Future<void> _salinKode(String kode) async {
    await Clipboard.setData(ClipboardData(text: kode));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Kode kos $kode disalin. Bagikan ke calon penghuni.'),
        backgroundColor: Colors.green.shade700,
      ),
    );
  }

  String _info(String label) => switch (label) {
        'Kamar & Sewa' =>
          _isOwner ? 'Tambah kamar dan terima penyewa' : 'Pilih kamar yang mau disewa',
        'Tagihan' => _isOwner ? 'Cek siapa yang sudah bayar' : 'Lihat dan bayar uang kos',
        'Keluhan' => _isOwner ? 'Laporan rusak dari penyewa' : 'Lapor kalau ada yang rusak',
        'Keuangan' => 'Uang masuk dan keluar',
        _ => '',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isi(context),
    );
  }

  Widget _isi(BuildContext context) {
    final data = _data;
    if (data == null) {
      if (_error != null) return _Gagal(onCoba: _cobaLagi);
      return const Center(child: CircularProgressIndicator());
    }

    final tema = Theme.of(context);
    final kos = data.kos;
    final menu = appMenu
        .where((m) =>
            m.tampilUntuk(widget.profile, data.hunian) &&
            !_isOwner)
        .toList();

    return RefreshIndicator(
      onRefresh: _muat,
      child: LayoutBuilder(
        builder: (context, box) {
          final kolom = box.maxWidth >= 900 ? 4 : (box.maxWidth >= 600 ? 3 : 2);
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: [
              Sampul(
                nama: widget.profile.nama,
                kos: '${widget.profile.labelRole}${kos != null ? ' • ${kos.nama}' : ''}',
                onProfil: widget.onProfil,
              ),
              Padding(padding: const EdgeInsets.all(20), child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (kos != null) ...[
                        const SizedBox(height: 14),
                        _KartuInfoKos(
                          kos: kos,
                          isOwner: _isOwner,
                          onCopyKode: () => _salinKode(kos.kode),
                          onEditKos: _bukaPengaturanKos,
                          onChatOwner: (kos.noWa != null && kos.noWa!.trim().isNotEmpty)
                              ? () => WaHelper.bukaWhatsApp(
                                    context,
                                    nomor: kos.noWa!,
                                    pesan:
                                        'Halo ${kos.namaOwner ?? 'Pemilik Kos'}, saya ${widget.profile.nama} dari ${kos.nama}.',
                                  )
                              : null,
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (data.ringkasan.isNotEmpty)
                        _Muncul(
                          index: 0,
                          child: _KartuRingkasan(items: data.ringkasan),
                        )
                      else if (data.hunian == StatusHunian.calon && !_isOwner)
                        _Muncul(
                          index: 0,
                          child: _BannerCalon(onGantiKos: _gantiKos),
                        ),
                      const SizedBox(height: 20),
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: kolom,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.95,
                        children: [
                          for (var i = 0; i < menu.length; i++)
                            _Muncul(
                              index: i + 1,
                              child: _Tombol(
                                item: menu[i],
                                info: _info(menu[i].label),
                                onTap: () => _bukaMenu(menu[i]),
                              ),
                            ),
                        ],
                      ),
                      if (_isOwner) ...[
                        const SizedBox(height: 16),
                        KartuKeuangan(kosId: widget.profile.kosId),
                      ],
                    ],
                  ),
                ),
              )),
            ],
          );
        },
      ),
    );
  }
}

PageRoute<T> _rute<T>(Widget halaman) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (_, __, ___) => halaman,
    transitionsBuilder: (_, anim, __, child) {
      final curve = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curve,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curve),
          child: child,
        ),
      );
    },
  );
}

class _KartuInfoKos extends StatelessWidget {
  const _KartuInfoKos({
    required this.kos,
    required this.isOwner,
    required this.onCopyKode,
    required this.onEditKos,
    this.onChatOwner,
  });

  final KosModel kos;
  final bool isOwner;
  final VoidCallback onCopyKode;
  final VoidCallback onEditKos;
  final VoidCallback? onChatOwner;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.home_work_outlined, color: tema.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    kos.nama,
                    style: tema.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                if (isOwner)
                  InkWell(
                    onTap: onCopyKode,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: tema.colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            kos.kode,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              letterSpacing: 0.8,
                              color: tema.colorScheme.onSecondaryContainer,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.copy,
                            size: 14,
                            color: tema.colorScheme.onSecondaryContainer,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            if (kos.alamat != null && kos.alamat!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                kos.alamat!,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
            ],
            if (!isOwner && onChatOwner != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: onChatOwner,
                icon: const Icon(Icons.chat_outlined, size: 18),
                label: const Text('Hubungi Pemilik via WhatsApp'),
              ),
            ],
            if (isOwner) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Kirim kode ini ke calon penyewa',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ),
                  TextButton(
                    onPressed: onEditKos,
                    child: const Text('Ubah Info'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Muncul extends StatefulWidget {
  const _Muncul({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  State<_Muncul> createState() => _MunculState();
}

class _MunculState extends State<_Muncul> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    _opacity = curve;
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(curve);
    Future.delayed(Duration(milliseconds: 35 * widget.index), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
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
      padding: const EdgeInsets.symmetric(horizontal: 6),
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
  const _BannerCalon({required this.onGantiKos});
  final VoidCallback onGantiKos;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card.filled(
      color: tema.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.info_outline),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Kamu belum jadi penghuni aktif',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Pilih kamar di menu Kamar & Booking, lalu ajukan sewa. '
              'Tagihan dan Keluhan terbuka setelah booking disetujui pemilik kos.',
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onGantiKos,
                child: const Text('Ganti Kode Kos'),
              ),
            ),
          ],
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

/// Tombol menu dengan penjelasan singkat, mengecil sedikit saat ditekan.
class _Tombol extends StatefulWidget {
  const _Tombol({required this.item, required this.info, required this.onTap});
  final MenuItemData item;
  final String info;
  final VoidCallback onTap;

  @override
  State<_Tombol> createState() => _TombolState();
}

class _TombolState extends State<_Tombol> {
  bool _ditekan = false;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return AnimatedScale(
      scale: _ditekan ? 0.95 : 1,
      duration: const Duration(milliseconds: 120),
      child: Card.outlined(
        margin: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: widget.onTap,
          onHighlightChanged: (v) => setState(() => _ditekan = v),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: tema.colorScheme.primaryContainer,
                  child: Icon(widget.item.icon),
                ),
                const Spacer(),
                Text(widget.item.label,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(widget.info,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
