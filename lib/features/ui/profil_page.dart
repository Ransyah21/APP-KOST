import 'package:flutter/material.dart';
import '../kamar/screens/pengaturan_kos_screen.dart';
import '../login/models/kos_model.dart';
import '../login/models/user_profile.dart';
import '../login/services/auth_service.dart';
import 'tema.dart';

class ProfilPage extends StatelessWidget {
  const ProfilPage({super.key, required this.profile, this.kos});
  final UserProfile profile;
  final KosModel? kos;

  Widget _baris(IconData ikon, String judul, String isi, [VoidCallback? onTap]) => Card(
        child: ListTile(
          leading: Icon(ikon, color: teal),
          title: Text(judul),
          subtitle: Text(isi),
          trailing: onTap == null ? null : const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final nama = profile.nama.trim();
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CircleAvatar(
              radius: 48,
              backgroundColor: teal,
              child: Text(nama.isEmpty ? '?' : nama[0].toUpperCase(),
                  style: const TextStyle(fontSize: 40, color: Colors.white)),
            ),
          ),
          const SizedBox(height: 12),
          Text(nama, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          Text(profile.labelRole, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          if (kos != null) _baris(Icons.home_work_outlined, 'Kos', kos!.nama),
          if (kos != null && profile.isOwner)
            _baris(Icons.key_outlined, 'Kode kos', kos!.kode),
          if (profile.isOwner)
            _baris(Icons.settings_outlined, 'Pengaturan kos', 'Alamat, rekening, nomor WA', () {
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => PengaturanKosScreen(kosId: profile.kosId)));
            }),
          _baris(Icons.logout, 'Keluar', 'Ganti atau tutup akun', AuthService.instance.logout),
        ],
      ),
    );
  }
}
