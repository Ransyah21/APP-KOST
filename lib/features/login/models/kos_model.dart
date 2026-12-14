/// Model data sebuah properti kos (tabel `kos`).
class KosModel {
  const KosModel({
    required this.id,
    required this.kode,
    required this.nama,
    required this.status,
    this.namaOwner,
    this.noWa,
    this.alamat,
    this.patokan,
    this.linkMaps,
    this.fotoDepanUrl,
    this.bank,
    this.noRekening,
    this.atasNama,
    this.catatanAdmin,
    this.ownerId,
    this.createdAt,
  });

  final String id;
  final String kode;
  final String nama;
  final String status; // 'menunggu_verifikasi', 'disetujui', 'ditolak'
  final String? namaOwner;
  final String? noWa;
  final String? alamat;
  final String? patokan;
  final String? linkMaps;
  final String? fotoDepanUrl;
  final String? bank;
  final String? noRekening;
  final String? atasNama;
  final String? catatanAdmin;
  final String? ownerId;
  final DateTime? createdAt;

  bool get isDisetujui => status == 'disetujui';
  bool get isMenunggu => status == 'menunggu_verifikasi';
  bool get isDitolak => status == 'ditolak';

  factory KosModel.fromMap(Map<String, dynamic> m) {
    return KosModel(
      id: m['id']?.toString() ?? '',
      kode: m['kode']?.toString() ?? '',
      nama: m['nama']?.toString() ?? 'Kos',
      status: m['status']?.toString() ?? 'menunggu_verifikasi',
      namaOwner: m['nama_owner']?.toString(),
      noWa: m['no_wa']?.toString(),
      alamat: m['alamat']?.toString(),
      patokan: m['patokan']?.toString(),
      linkMaps: m['link_maps']?.toString(),
      fotoDepanUrl: m['foto_depan_url']?.toString(),
      bank: m['bank']?.toString(),
      noRekening: m['no_rekening']?.toString(),
      atasNama: m['atas_nama']?.toString(),
      catatanAdmin: m['catatan_admin']?.toString(),
      ownerId: m['owner_id']?.toString(),
      createdAt: m['created_at'] != null
          ? DateTime.tryParse(m['created_at'].toString())
          : null,
    );
  }
}
