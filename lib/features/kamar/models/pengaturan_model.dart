// lib/features/kamar/models/pengaturan_model.dart

class PengaturanKos {
  final int id;
  final String? kosId;
  final String? kode;
  final String? namaKos;
  final String? namaOwner;
  final String? noWa;
  final String? alamat;
  final String? patokan;
  final String? linkMaps;
  final String? fotoDepanUrl;
  final String? bank;
  final String? noRekening;
  final String? atasNama;

  PengaturanKos({
    this.id = 1,
    this.kosId,
    this.kode,
    this.namaKos,
    this.namaOwner,
    this.noWa,
    this.alamat,
    this.patokan,
    this.linkMaps,
    this.fotoDepanUrl,
    this.bank,
    this.noRekening,
    this.atasNama,
  });

  /// Factory untuk memetakan data JSON dari tabel `kos` maupun `pengaturan_kos`
  factory PengaturanKos.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    return PengaturanKos(
      id: rawId is int ? rawId : 1,
      kosId: rawId is String ? rawId : json['kos_id']?.toString(),
      kode: json['kode'] as String?,
      namaKos: (json['nama'] ?? json['nama_kos']) as String?,
      namaOwner: json['nama_owner'] as String?,
      noWa: json['no_wa'] as String?,
      alamat: json['alamat'] as String?,
      patokan: json['patokan'] as String?,
      linkMaps: json['link_maps'] as String?,
      fotoDepanUrl: json['foto_depan_url'] as String?,
      bank: json['bank'] as String?,
      noRekening: json['no_rekening'] as String?,
      atasNama: json['atas_nama'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': kosId ?? id,
      'nama_kos': namaKos?.trim(),
      'nama_owner': namaOwner?.trim(),
      'no_wa': noWa?.trim(),
      'alamat': alamat?.trim(),
      'patokan': patokan?.trim(),
      'link_maps': linkMaps?.trim(),
      'bank': bank?.trim(),
      'no_rekening': noRekening?.trim(),
      'atas_nama': atasNama?.trim(),
    };
  }

  bool get hasWhatsApp => noWa != null && noWa!.trim().isNotEmpty;
}
