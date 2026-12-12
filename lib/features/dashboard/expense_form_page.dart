import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dashboard_repository.dart';
import 'format.dart';

class ExpenseFormPage extends StatefulWidget {
  const ExpenseFormPage({super.key, required this.kostId});
  final String kostId;

  @override
  State<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends State<ExpenseFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _repo = DashboardRepository();
  final _deskripsi = TextEditingController();
  final _jumlah = TextEditingController();
  String _kategori = kategoriPengeluaran.first;
  DateTime _tanggal = DateTime.now();
  bool _menyimpan = false;

  @override
  void dispose() {
    _deskripsi.dispose();
    _jumlah.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d != null) setState(() => _tanggal = d);
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _menyimpan = true);
    try {
      await _repo.tambahPengeluaran(
        kostId: widget.kostId,
        kategori: _kategori,
        deskripsi: _deskripsi.text.trim().isEmpty ? null : _deskripsi.text.trim(),
        jumlah: double.parse(_jumlah.text),
        tanggal: _tanggal,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Catat pengeluaran')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              value: _kategori,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: [
                for (final k in kategoriPengeluaran)
                  DropdownMenuItem(value: k, child: Text(k)),
              ],
              onChanged: (v) => setState(() => _kategori = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _deskripsi,
              decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _jumlah,
              decoration:
                  const InputDecoration(labelText: 'Jumlah', prefixText: 'Rp '),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (v) {
                final n = double.tryParse(v ?? '');
                return (n == null || n <= 0) ? 'Isi jumlah lebih dari 0' : null;
              },
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pilihTanggal,
              child: InputDecorator(
                decoration: const InputDecoration(
                    labelText: 'Tanggal', suffixIcon: Icon(Icons.calendar_today)),
                child: Text(tanggalIndo(_tanggal)),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _menyimpan ? null : _simpan,
              child: _menyimpan
                  ? const SizedBox(
                      height: 20, width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
