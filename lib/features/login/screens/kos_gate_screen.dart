import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../kamar/utils/wa_helper.dart';
import '../models/kos_model.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/kos_service.dart';

/// Gerbang sebelum masuk ke menu utama jika akun belum terhubung ke kos yang aktif,
/// atau jika kos pemilik masih menunggu verifikasi / ditolak admin.
class KosGateScreen extends StatefulWidget {
  const KosGateScreen({
    super.key,
    required this.profile,
    required this.onCompleted,
    this.initialKos,
  });

  final UserProfile profile;
  final KosModel? initialKos;
  final Future<void> Function() onCompleted;

  @override
  State<KosGateScreen> createState() => _KosGateScreenState();
}

class _KosGateScreenState extends State<KosGateScreen> {
  final _kodeFormKey = GlobalKey<FormState>();
  final _daftarFormKey = GlobalKey<FormState>();

  final _kodeCtrl = TextEditingController();
  late final TextEditingController _namaKosCtrl;
  late final TextEditingController _namaOwnerCtrl;
  late final TextEditingController _noWaCtrl;
  late final TextEditingController _alamatCtrl;
  late final TextEditingController _patokanCtrl;
  late final TextEditingController _mapsCtrl;
  late final TextEditingController _bankCtrl;
  late final TextEditingController _noRekCtrl;
  late final TextEditingController _atasNamaCtrl;

  int _modeIndex = 0; // 0 = Gabung Kode Kos, 1 = Daftarkan Kos Baru
  bool _ajukanUlangMode = false;
  bool _loading = false;

  Uint8List? _fotoDepanBytes;
  String? _fotoDepanName;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final k = widget.initialKos;
    _namaKosCtrl = TextEditingController(text: k?.nama ?? '');
    _namaOwnerCtrl =
        TextEditingController(text: k?.namaOwner ?? widget.profile.nama);
    _noWaCtrl = TextEditingController(text: k?.noWa ?? widget.profile.noHp ?? '');
    _alamatCtrl = TextEditingController(text: k?.alamat ?? '');
    _patokanCtrl = TextEditingController(text: k?.patokan ?? '');
    _mapsCtrl = TextEditingController(text: k?.linkMaps ?? '');
    _bankCtrl = TextEditingController(text: k?.bank ?? '');
    _noRekCtrl = TextEditingController(text: k?.noRekening ?? '');
    _atasNamaCtrl = TextEditingController(text: k?.atasNama ?? '');
  }

  @override
  void dispose() {
    _kodeCtrl.dispose();
    _namaKosCtrl.dispose();
    _namaOwnerCtrl.dispose();
    _noWaCtrl.dispose();
    _alamatCtrl.dispose();
    _patokanCtrl.dispose();
    _mapsCtrl.dispose();
    _bankCtrl.dispose();
    _noRekCtrl.dispose();
    _atasNamaCtrl.dispose();
    super.dispose();
  }

  Future<void> _pilihFotoDepan() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1400,
      imageQuality: 85,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _fotoDepanBytes = bytes;
      _fotoDepanName = picked.name;
    });
  }

  Future<void> _submitGabung() async {
    if (!_kodeFormKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await KosService.instance.gabungKos(_kodeCtrl.text);
      await widget.onCompleted();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AuthService.pesanError(e)),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitDaftarKos() async {
    if (!_daftarFormKey.currentState!.validate()) return;
    if (_fotoDepanBytes == null &&
        (widget.initialKos?.fotoDepanUrl == null ||
            widget.initialKos!.fotoDepanUrl!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unggah foto tampak depan kos untuk verifikasi keaslian.',
          ),
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      await KosService.instance.buatKos(
        nama: _namaKosCtrl.text,
        namaOwner: _namaOwnerCtrl.text,
        noWa: _noWaCtrl.text,
        alamat: _alamatCtrl.text,
        patokan: _patokanCtrl.text,
        linkMaps: _mapsCtrl.text,
        fotoDepanBytes: _fotoDepanBytes,
        fotoDepanFileName: _fotoDepanName,
        existingFotoDepanUrl: widget.initialKos?.fotoDepanUrl,
        bank: _bankCtrl.text,
        noRekening: _noRekCtrl.text,
        atasNama: _atasNamaCtrl.text,
      );
      if (mounted) {
        setState(() => _ajukanUlangMode = false);
      }
      await widget.onCompleted();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AuthService.pesanError(e)),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _keluar() async {
    await AuthService.instance.logout();
  }

  @override
  Widget build(BuildContext context) {
    final kos = widget.initialKos;

    // Jika kos ada dan sedang menunggu verifikasi admin
    if (kos != null && kos.isMenunggu) {
      return _StatusMenungguView(
        kos: kos,
        loading: _loading,
        onRefresh: () async {
          setState(() => _loading = true);
          await widget.onCompleted();
          if (mounted) setState(() => _loading = false);
        },
        onLogout: _keluar,
      );
    }

    // Jika pengajuan kos ditolak admin (tampilkan alasan + tombol edit ulang)
    if (kos != null && kos.isDitolak && !_ajukanUlangMode) {
      return _StatusDitolakView(
        kos: kos,
        onPerbaiki: () => setState(() => _ajukanUlangMode = true),
        onLogout: _keluar,
      );
    }

    final isResubmit = kos != null && kos.isDitolak && _ajukanUlangMode;

    return Scaffold(
      appBar: AppBar(
        title: Text(isResubmit ? 'Ajukan Ulang Kos' : 'Pilih atau Daftarkan Kos'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: _loading ? null : _keluar,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Halo, ${widget.profile.nama}',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isResubmit
                        ? 'Perbarui data kos Anda lalu kirim ulang untuk verifikasi.'
                        : 'Masukkan kode kos dari pemilik jika kamu calon penghuni, atau daftarkan kos baru jika kamu pemilik kos.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey.shade700,
                        ),
                  ),
                  const SizedBox(height: 20),
                  if (!isResubmit) ...[
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment<int>(
                          value: 0,
                          icon: Icon(Icons.key_outlined),
                          label: Text('Gabung Kode Kos'),
                        ),
                        ButtonSegment<int>(
                          value: 1,
                          icon: Icon(Icons.add_business_outlined),
                          label: Text('Daftar Pemilik Kos'),
                        ),
                      ],
                      selected: {_modeIndex},
                      onSelectionChanged: _loading
                          ? null
                          : (s) => setState(() => _modeIndex = s.first),
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (_modeIndex == 0 && !isResubmit)
                    _buildFormGabung(context)
                  else
                    _buildFormDaftarKos(context, isResubmit: isResubmit),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormGabung(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _kodeFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Masuk sebagai Penghuni',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Minta kode unik (contoh: KOS-0001) dari pemilik kos kamu.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _kodeCtrl,
                enabled: !_loading,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Kode Kos *',
                  hintText: 'Contoh: KOS-0001',
                  prefixIcon: Icon(Icons.qr_code_2_outlined),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Kode kos wajib diisi';
                  }
                  if (v.trim().length < 4) {
                    return 'Kode kos minimal 4 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                onPressed: _loading ? null : _submitGabung,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login),
                label: const Text('Gabung ke Kos'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormDaftarKos(BuildContext context, {required bool isResubmit}) {
    final existingPhoto = widget.initialKos?.fotoDepanUrl;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _daftarFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Daftarkan Kos Baru',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Pendaftaran pemilik kos akan diverifikasi admin sebelum kode kos aktif untuk mencegah akun palsu.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _namaKosCtrl,
                enabled: !_loading,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama Kos *',
                  hintText: 'Contoh: Kos Griya Melati',
                  prefixIcon: Icon(Icons.home_work_outlined),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nama kos wajib diisi' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _namaOwnerCtrl,
                enabled: !_loading,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama Pemilik *',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Nama pemilik wajib diisi' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _noWaCtrl,
                enabled: !_loading,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Nomor WhatsApp Aktif *',
                  hintText: 'Contoh: 081234567890',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Nomor WhatsApp wajib diisi';
                  }
                  if (WaHelper.normalisasiNomor(v).length < 10) {
                    return 'Nomor WhatsApp minimal 9 digit';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _alamatCtrl,
                enabled: !_loading,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Alamat Lengkap Kos *',
                  hintText: 'Jl. Contoh No. 10, Kecamatan, Kota',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Alamat kos wajib diisi' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _patokanCtrl,
                enabled: !_loading,
                decoration: const InputDecoration(
                  labelText: 'Patokan Lokasi',
                  hintText: 'Contoh: 100m belakang gerbang kampus',
                  prefixIcon: Icon(Icons.signpost_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _mapsCtrl,
                enabled: !_loading,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'Link Google Maps (Opsional)',
                  hintText: 'https://maps.app.goo.gl/...',
                  prefixIcon: Icon(Icons.map_outlined),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Foto Tampak Depan Kos *',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (_fotoDepanBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    _fotoDepanBytes!,
                    height: 170,
                    fit: BoxFit.cover,
                  ),
                )
              else if (existingPhoto != null && existingPhoto.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    existingPhoto,
                    height: 170,
                    fit: BoxFit.cover,
                  ),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _loading ? null : _pilihFotoDepan,
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(
                  _fotoDepanBytes == null &&
                          (existingPhoto == null || existingPhoto.isEmpty)
                      ? 'Pilih Foto Tampak Depan Kos'
                      : 'Ganti Foto Tampak Depan Kos',
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Info Rekening Pembayaran (Opsional)',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _bankCtrl,
                enabled: !_loading,
                decoration: const InputDecoration(
                  labelText: 'Nama Bank',
                  hintText: 'Contoh: BCA / BRI / Mandiri',
                  prefixIcon: Icon(Icons.account_balance_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noRekCtrl,
                enabled: !_loading,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nomor Rekening',
                  prefixIcon: Icon(Icons.credit_card_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _atasNamaCtrl,
                enabled: !_loading,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Atas Nama Rekening',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                onPressed: _loading ? null : _submitDaftarKos,
                icon: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined),
                label: Text(
                  isResubmit ? 'Kirim Ulang Pengajuan Kos' : 'Ajukan Pendaftaran Kos',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusMenungguView extends StatelessWidget {
  const _StatusMenungguView({
    required this.kos,
    required this.loading,
    required this.onRefresh,
    required this.onLogout,
  });

  final KosModel kos;
  final bool loading;
  final VoidCallback onRefresh;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi Kos'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: onLogout,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.orange.shade100,
                        child: Icon(
                          Icons.hourglass_top_rounded,
                          size: 32,
                          color: Colors.orange.shade800,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Menunggu Verifikasi Admin',
                        style: tema.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Pengajuan kos "${kos.nama}" sedang diperiksa. Setelah disetujui, kode kos kamu akan aktif dan kamar bisa langsung dikelola.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade700, height: 1.4),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Calon Kode Kos',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              kos.kode,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (kos.alamat != null && kos.alamat!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          kos.alamat!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: loading ? null : onRefresh,
                        icon: loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh),
                        label: const Text('Cek Status Verifikasi'),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: onLogout,
                        child: const Text('Keluar dari Akun'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusDitolakView extends StatelessWidget {
  const _StatusDitolakView({
    required this.kos,
    required this.onPerbaiki,
    required this.onLogout,
  });

  final KosModel kos;
  final VoidCallback onPerbaiki;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Status Pengajuan Kos'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: onLogout,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.red.shade100,
                        child: Icon(
                          Icons.cancel_outlined,
                          size: 32,
                          color: Colors.red.shade700,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Pengajuan Kos Ditolak',
                        style: tema.textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        kos.catatanAdmin?.isNotEmpty == true
                            ? 'Alasan: ${kos.catatanAdmin}'
                            : 'Data atau foto tampak depan kos belum memenuhi syarat verifikasi.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: onPerbaiki,
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Perbaiki & Ajukan Ulang'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
