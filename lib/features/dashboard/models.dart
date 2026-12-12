class Expense {
  final String id;
  final String kostId;
  final String kategori;
  final String? deskripsi;
  final double jumlah;
  final DateTime tanggal;

  const Expense({
    required this.id,
    required this.kostId,
    required this.kategori,
    required this.jumlah,
    required this.tanggal,
    this.deskripsi,
  });

  factory Expense.fromMap(Map<String, dynamic> m) => Expense(
        id: m['id'] as String,
        kostId: m['kost_id'] as String,
        kategori: m['kategori'] as String,
        deskripsi: m['deskripsi'] as String?,
        jumlah: (m['jumlah'] as num).toDouble(),
        tanggal: DateTime.parse(m['tanggal'] as String),
      );
}

class RingkasanBulan {
  final int bulan; // 1..12
  final double pemasukan;
  final double pengeluaran;

  const RingkasanBulan(this.bulan, this.pemasukan, this.pengeluaran);

  factory RingkasanBulan.fromMap(Map<String, dynamic> m) => RingkasanBulan(
        m['bulan'] as int,
        (m['pemasukan'] as num).toDouble(),
        (m['pengeluaran'] as num).toDouble(),
      );
}
