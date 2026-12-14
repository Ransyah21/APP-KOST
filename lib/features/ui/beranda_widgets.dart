import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../dashboard/dashboard_page.dart';
import 'tema.dart';

/// Sampul beranda: gradasi yang memudar ke latar, avatar membuka Profil.
class Sampul extends StatelessWidget {
  const Sampul({super.key, required this.nama, required this.kos, this.onProfil});
  final String nama;
  final String kos;
  final VoidCallback? onProfil;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 210,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B6E77), teal, Color(0xFFF1F3F4)],
          stops: [0, .65, 1],
        ),
      ),
      child: Stack(children: [
        const Positioned(
          right: -20,
          top: 20,
          child: Icon(Icons.apartment_rounded, size: 170, color: Colors.white24),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              GestureDetector(
                onTap: onProfil,
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.white,
                  child: Text(nama.isEmpty ? '?' : nama[0].toUpperCase(),
                      style: const TextStyle(fontSize: 22, color: teal)),
                ),
              ),
              const Spacer(),
              Text('Halo, $nama',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
              Text(kos, style: const TextStyle(color: Colors.white)),
              const SizedBox(height: 16),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Keuangan bulan ini, langsung di beranda pemilik.
class KartuKeuangan extends StatefulWidget {
  const KartuKeuangan({super.key, required this.kosId});
  final String? kosId;
  @override
  State<KartuKeuangan> createState() => _KartuKeuanganState();
}

class _KartuKeuanganState extends State<KartuKeuangan> {
  late final Future<dynamic> _data = Supabase.instance.client.rpc('ringkasan_bulanan',
      params: {'p_kos_id': widget.kosId, 'p_tahun': DateTime.now().year});

  String _rp(num v) =>
      'Rp ${v.round().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.')}';

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _data,
      builder: (context, snap) {
        num masuk = 0, keluar = 0;
        for (final r in (snap.data as List? ?? [])) {
          if (r['bulan'] == DateTime.now().month) {
            masuk = num.parse('${r['pemasukan'] ?? 0}');
            keluar = num.parse('${r['pengeluaran'] ?? 0}');
          }
        }
        Widget baris(String label, num v, Color warna) => TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: v.toDouble()),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, x, __) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Expanded(child: Text(label)),
                  Text(_rp(x),
                      style: TextStyle(fontWeight: FontWeight.bold, color: warna)),
                ]),
              ),
            );
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Keuangan bulan ini',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              if (snap.hasError)
                const Text('Data belum bisa dimuat.')
              else ...[
                baris('Uang masuk', masuk, Colors.green.shade700),
                baris('Uang keluar', keluar, Colors.red.shade700),
                baris('Sisa', masuk - keluar, gelap),
              ],
              TextButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => DashboardPage(kostId: widget.kosId))),
                child: const Text('Rincian & catat pengeluaran'),
              ),
            ]),
          ),
        );
      },
    );
  }
}
