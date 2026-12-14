import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'dashboard_repository.dart';
import 'expense_form_page.dart';
import 'expense_list_page.dart';
import 'format.dart';
import 'models.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, this.kostId});

  final String? kostId;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _repo = DashboardRepository();
  int _tahun = DateTime.now().year;
  String? _kostId;
  late Future<List<RingkasanBulan>> _future = _muat();

  Future<List<RingkasanBulan>> _muat() async {
    _kostId ??= widget.kostId ?? await _repo.kostIdSaatIni();
    return _repo.ringkasanBulanan(_kostId!, _tahun);
  }

  void _reload() => setState(() => _future = _muat());

  void _gantiTahun(int delta) {
    _tahun += delta;
    _reload();
  }

  Future<void> _bukaForm() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ExpenseFormPage(kostId: _kostId!)),
    );
    if (saved == true) _reload();
  }

  Future<void> _bukaDaftar() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => ExpenseListPage(kostId: _kostId!, tahun: _tahun)),
    );
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Keuangan')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _kostId == null ? null : _bukaForm,
        icon: const Icon(Icons.add),
        label: const Text('Catat pengeluaran'),
      ),
      body: FutureBuilder<List<RingkasanBulan>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('Gagal memuat data.\n${snap.error}',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _reload, child: const Text('Coba lagi')),
                ]),
              ),
            );
          }
          final data = snap.data!;
          final masuk = data.fold<double>(0, (s, e) => s + e.pemasukan);
          final keluar = data.fold<double>(0, (s, e) => s + e.pengeluaran);
          final selisih = masuk - keluar;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                _PilihTahun(
                  tahun: _tahun,
                  onPrev: () => _gantiTahun(-1),
                  onNext: () => _gantiTahun(1),
                ),
                const SizedBox(height: 8),
                _KartuAngka(
                    label: 'Total pemasukan',
                    nilai: masuk,
                    ikon: Icons.south_west,
                    warna: Colors.green),
                _KartuAngka(
                    label: 'Total pengeluaran',
                    nilai: keluar,
                    ikon: Icons.north_east,
                    warna: Colors.red),
                _KartuAngka(
                    label: 'Selisih (laba/rugi)',
                    nilai: selisih,
                    ikon: Icons.account_balance_wallet_outlined,
                    warna: selisih >= 0 ? Colors.teal : Colors.deepOrange),
                const SizedBox(height: 16),
                Text('Pemasukan vs pengeluaran per bulan',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                SizedBox(height: 240, child: _GrafikBulanan(data: data)),
                const SizedBox(height: 8),
                const _Legenda(),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _kostId == null ? null : _bukaDaftar,
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('Lihat daftar pengeluaran'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PilihTahun extends StatelessWidget {
  const _PilihTahun(
      {required this.tahun, required this.onPrev, required this.onNext});
  final int tahun;
  final VoidCallback onPrev, onNext;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(onPressed: onPrev, icon: const Icon(Icons.chevron_left)),
          Text('$tahun', style: Theme.of(context).textTheme.titleLarge),
          IconButton(onPressed: onNext, icon: const Icon(Icons.chevron_right)),
        ],
      );
}

class _KartuAngka extends StatelessWidget {
  const _KartuAngka(
      {required this.label,
      required this.nilai,
      required this.ikon,
      required this.warna});
  final String label;
  final double nilai;
  final IconData ikon;
  final Color warna;
  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: CircleAvatar(
              backgroundColor: warna.withValues(alpha: 0.12),
              child: Icon(ikon, color: warna)),
          title: Text(label),
          subtitle: Text(rupiah(nilai),
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(color: warna, fontWeight: FontWeight.w600)),
        ),
      );
}

class _GrafikBulanan extends StatelessWidget {
  const _GrafikBulanan({required this.data});
  final List<RingkasanBulan> data;
  @override
  Widget build(BuildContext context) {
    final maxY = data
        .expand((e) => [e.pemasukan, e.pengeluaran])
        .fold<double>(0, (m, v) => v > m ? v : m);
    return BarChart(
      BarChartData(
        maxY: maxY == 0 ? 1 : maxY * 1.15,
        gridData: const FlGridData(drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              getTitlesWidget: (v, meta) => v == meta.max
                  ? const SizedBox.shrink()
                  : Text(_singkat(v), style: const TextStyle(fontSize: 10)),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, meta) => SideTitleWidget(
                meta: meta,
                child: Text(bulanPendek[v.toInt()],
                    style: const TextStyle(fontSize: 9)),
              ),
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, _, rod, rodIndex) => BarTooltipItem(
              '${rodIndex == 0 ? "Masuk" : "Keluar"}\n${rupiah(rod.toY)}',
              const TextStyle(color: Colors.white, fontSize: 11),
            ),
          ),
        ),
        barGroups: [
          for (final e in data)
            BarChartGroupData(x: e.bulan - 1, barsSpace: 2, barRods: [
              BarChartRodData(
                  toY: e.pemasukan,
                  color: Colors.green,
                  width: 6,
                  borderRadius: BorderRadius.circular(2)),
              BarChartRodData(
                  toY: e.pengeluaran,
                  color: Colors.red,
                  width: 6,
                  borderRadius: BorderRadius.circular(2)),
            ]),
        ],
      ),
    );
  }

  String _singkat(double v) {
    if (v >= 1e6) return '${(v / 1e6).toStringAsFixed(v % 1e6 == 0 ? 0 : 1)}jt';
    if (v >= 1e3) return '${(v / 1e3).toStringAsFixed(0)}rb';
    return v.toStringAsFixed(0);
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda();
  @override
  Widget build(BuildContext context) => const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.circle, size: 10, color: Colors.green),
          SizedBox(width: 4),
          Text('Pemasukan'),
          SizedBox(width: 16),
          Icon(Icons.circle, size: 10, color: Colors.red),
          SizedBox(width: 4),
          Text('Pengeluaran'),
        ],
      );
}
