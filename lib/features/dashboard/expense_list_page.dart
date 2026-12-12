import 'package:flutter/material.dart';

import 'dashboard_repository.dart';
import 'format.dart';
import 'models.dart';

/// Daftar pengeluaran per bulan + total periode (wireframe 6.5).
class ExpenseListPage extends StatefulWidget {
  const ExpenseListPage({super.key, required this.kostId, required this.tahun});
  final String kostId;
  final int tahun;

  @override
  State<ExpenseListPage> createState() => _ExpenseListPageState();
}

class _ExpenseListPageState extends State<ExpenseListPage> {
  final _repo = DashboardRepository();
  late int _bulan = DateTime.now().year == widget.tahun ? DateTime.now().month : 1;
  late Future<List<Expense>> _future = _muat();

  Future<List<Expense>> _muat() => _repo.daftarPengeluaran(
        widget.kostId,
        dari: DateTime(widget.tahun, _bulan, 1),
        sampai: DateTime(widget.tahun, _bulan + 1, 0),
      );

  void _ganti(int delta) => setState(() {
        _bulan = ((_bulan - 1 + delta) % 12) + 1;
        _future = _muat();
      });

  Future<void> _hapus(Expense e) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus pengeluaran?'),
        content: Text('${e.kategori} • ${rupiah(e.jumlah)}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (ya != true) return;
    await _repo.hapusPengeluaran(e.id);
    setState(() => _future = _muat());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar pengeluaran')),
      body: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(
              onPressed: () => _ganti(-1), icon: const Icon(Icons.chevron_left)),
          Text('${namaBulan[_bulan - 1]} ${widget.tahun}',
              style: Theme.of(context).textTheme.titleMedium),
          IconButton(
              onPressed: () => _ganti(1), icon: const Icon(Icons.chevron_right)),
        ]),
        Expanded(
          child: FutureBuilder<List<Expense>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Center(child: Text('Gagal memuat: ${snap.error}'));
              }
              final list = snap.data!;
              if (list.isEmpty) {
                return const Center(child: Text('Belum ada pengeluaran.'));
              }
              final total = list.fold<double>(0, (s, e) => s + e.jumlah);
              return Column(children: [
                Expanded(
                  child: ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final e = list[i];
                      return ListTile(
                        title: Text(e.kategori),
                        subtitle: Text([
                          tanggalIndo(e.tanggal),
                          if (e.deskripsi != null) e.deskripsi!,
                        ].join(' • ')),
                        trailing: Text(rupiah(e.jumlah)),
                        onLongPress: () => _hapus(e),
                      );
                    },
                  ),
                ),
                Material(
                  elevation: 4,
                  child: ListTile(
                    title: const Text('Total bulan ini'),
                    trailing: Text(rupiah(total),
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                ),
              ]);
            },
          ),
        ),
      ]),
    );
  }
}
