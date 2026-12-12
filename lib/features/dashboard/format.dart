import 'package:intl/intl.dart';

final _rp = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

String rupiah(num v) => _rp.format(v);

const namaBulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

const bulanPendek = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String tanggalIndo(DateTime d) =>
    '${d.day} ${bulanPendek[d.month - 1]} ${d.year}';

const kategoriPengeluaran = [
  'Listrik', 'Air', 'Internet', 'Perbaikan', 'Kebersihan', 'Lainnya',
];
