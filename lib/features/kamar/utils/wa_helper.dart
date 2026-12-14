// lib/features/kamar/utils/wa_helper.dart

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class WaHelper {
  /// Mengubah nomor HP menjadi format standar WhatsApp internasional (62xxxx)
  /// Mendukung input: 08xx, +62xx, 62xx, maupun yang mengandung spasi atau tanda hubung (-).
  static String normalisasiNomor(String nomor) {
    // 1. Ambil hanya karakter angka
    String clean = nomor.replaceAll(RegExp(r'\D'), '');

    // 2. Jika diawali dengan '0', ganti '0' dengan kode negara '62' (misal: 0812 -> 62812)
    if (clean.startsWith('0')) {
      clean = '62${clean.substring(1)}';
    }

    // 3. Jika diawali '+62', pembersihan regex di atas sudah menyisakan '62'
    return clean;
  }

  /// Membuka aplikasi WhatsApp via link wa.me
  /// Memakai launchUrl dengan mode: LaunchMode.externalApplication
  /// Tanpa canLaunchUrl (sesuai instruksi), dan menampilkan SnackBar jika terjadi kegagalan.
  static Future<void> bukaWhatsApp(
    BuildContext context, {
    required String nomor,
    required String pesan,
  }) async {
    final String nomorClean = normalisasiNomor(nomor);

    if (nomorClean.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nomor WhatsApp tujuan tidak valid.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Encode teks pesan agar aman dilewatkan ke query string URL
    final String pesanEncoded = Uri.encodeComponent(pesan);
    final String urlString = 'https://wa.me/$nomorClean?text=$pesanEncoded';
    final Uri uri = Uri.parse(urlString);

    try {
      final bool launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal membuka WhatsApp. Pastikan aplikasi WhatsApp terpasang.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tidak dapat membuka WhatsApp: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
