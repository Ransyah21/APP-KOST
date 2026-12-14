// lib/features/kamar/screens/kelola_booking_screen.dart

import 'package:flutter/material.dart';
import '../models/booking_model.dart';
import '../models/kamar_model.dart';
import '../services/kamar_service.dart';
import '../utils/wa_helper.dart';

class KelolaBookingScreen extends StatefulWidget {
  const KelolaBookingScreen({super.key, this.kosId});

  final String? kosId;

  @override
  State<KelolaBookingScreen> createState() => _KelolaBookingScreenState();
}

class _KelolaBookingScreenState extends State<KelolaBookingScreen> {
  final KamarService _kamarService = KamarService();

  String _selectedFilter = 'Semua';
  late Future<List<BookingModel>> _futureBooking;
  String? _processingBookingId;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  void _refreshData() {
    setState(() {
      _futureBooking = _kamarService.getDaftarBooking(
        statusFilter: _selectedFilter == 'Semua' ? null : _selectedFilter,
        kosId: widget.kosId,
      );
    });
  }

  Future<void> _konfirmasiSetujui(BookingModel booking) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text(
            'Setujui Permohonan Sewa?',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Apakah Anda yakin ingin menyetujui sewa Kamar ${booking.nomorKamar ?? ''} oleh ${booking.nama}?\n\n'
            'Status kamar akan berubah menjadi "Terisi" dan pengajuan lain untuk kamar ini akan otomatis ditolak.',
            style: const TextStyle(fontSize: 14, color: Colors.black87),
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: const Text('Ya, Setujui'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      setState(() => _processingBookingId = booking.id);
      try {
        await _kamarService.setujuiBooking(
          bookingId: booking.id,
          kamarId: booking.kamarId,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Sewa Kamar ${booking.nomorKamar ?? ''} berhasil disetujui! Kamar kini berstatus "Terisi".',
              ),
              backgroundColor: Colors.green.shade700,
            ),
          );
          _refreshData();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$e'.replaceFirst('Exception: ', '')),
              backgroundColor: Colors.red.shade700,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _processingBookingId = null);
        }
      }
    }
  }

  Future<void> _konfirmasiTolak(BookingModel booking) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text(
            'Tolak Permohonan Sewa?',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Tolak permohonan sewa Kamar ${booking.nomorKamar ?? ''} oleh ${booking.nama}?',
            style: const TextStyle(fontSize: 14, color: Colors.black87),
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: const Text('Tolak Sewa'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      setState(() => _processingBookingId = booking.id);
      try {
        await _kamarService.tolakBooking(bookingId: booking.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Permohonan sewa dari ${booking.nama} telah ditolak.'),
              backgroundColor: Colors.grey.shade800,
            ),
          );
          _refreshData();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal menolak booking: $e'),
              backgroundColor: Colors.red.shade700,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _processingBookingId = null);
        }
      }
    }
  }

  Future<void> _konfirmasiCheckout(BookingModel booking) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: const Text(
            'Proses Penghuni Keluar?',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Tandai masa sewa ${booking.nama} di Kamar ${booking.nomorKamar ?? ''} sebagai selesai?\n\n'
            'Status kamar akan kembali menjadi "Kosong" agar bisa disewa penghuni baru.',
            style: const TextStyle(fontSize: 14, color: Colors.black87),
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: const Text('Ya, Check-out'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      setState(() => _processingBookingId = booking.id);
      try {
        await _kamarService.checkoutBooking(bookingId: booking.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${booking.nama} selesai menyewa. Kamar ${booking.nomorKamar ?? ''} kini kosong.',
              ),
              backgroundColor: Colors.blue.shade700,
            ),
          );
          _refreshData();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$e'.replaceFirst('Exception: ', '')),
              backgroundColor: Colors.red.shade700,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _processingBookingId = null);
        }
      }
    }
  }

  Future<void> _konfirmasiPindahKamar(BookingModel booking) async {
    List<KamarModel> kamarKosong = [];
    try {
      final semua = await _kamarService.getDaftarKamar(kosId: widget.kosId);
      kamarKosong = semua
          .where((k) => k.id != booking.kamarId && k.isKosong)
          .toList();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat kamar kosong: $e')),
        );
      }
      return;
    }

    if (!mounted) return;
    if (kamarKosong.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak ada kamar kosong lain yang tersedia untuk pindah.'),
        ),
      );
      return;
    }

    String? selectedId = kamarKosong.first.id;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Pindah Kamar Penghuni',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pindahkan ${booking.nama} dari Kamar ${booking.nomorKamar ?? ''} ke kamar kosong:',
                    style: const TextStyle(fontSize: 13, color: Colors.black87),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedId,
                    decoration: const InputDecoration(
                      labelText: 'Pilih Kamar Baru',
                      border: OutlineInputBorder(),
                    ),
                    items: kamarKosong
                        .map(
                          (k) => DropdownMenuItem<String>(
                            value: k.id,
                            child: Text('Kamar ${k.nomor} (${k.hargaFormatted})'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setDialogState(() => selectedId = val),
                  ),
                ],
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx, false),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: selectedId == null
                      ? null
                      : () => Navigator.pop(dialogCtx, true),
                  child: const Text('Ya, Pindahkan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true && selectedId != null && mounted) {
      setState(() => _processingBookingId = booking.id);
      try {
        await _kamarService.pindahKamar(
          bookingId: booking.id,
          kamarBaruId: selectedId!,
        );
        if (mounted) {
          final targetRoom = kamarKosong.firstWhere((k) => k.id == selectedId);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${booking.nama} berhasil dipindahkan ke Kamar ${targetRoom.nomor}.',
              ),
              backgroundColor: Colors.teal.shade700,
            ),
          );
          _refreshData();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$e'.replaceFirst('Exception: ', '')),
              backgroundColor: Colors.red.shade700,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _processingBookingId = null);
        }
      }
    }
  }

  String _getPesanWaForBooking(BookingModel booking) {
    final String nama = booking.nama;
    final String nomor = booking.nomorKamar ?? '';

    if (booking.isDisetujui) {
      return 'Halo $nama, pengajuan sewa Kamar $nomor Anda DISETUJUI.';
    } else if (booking.isSelesai) {
      return 'Halo $nama, terima kasih telah tinggal di Kamar $nomor kami.';
    } else if (booking.isDitolak) {
      return 'Halo $nama, mohon maaf pengajuan sewa Kamar $nomor belum bisa kami setujui.';
    } else {
      return 'Halo $nama, pengajuan sewa Kamar $nomor Anda sedang kami proses.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'Kelola Booking Sewa',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                _refreshData();
                await _futureBooking;
              },
              child: FutureBuilder<List<BookingModel>>(
                future: _futureBooking,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
                            const SizedBox(height: 12),
                            Text(
                              'Gagal mengambil data booking',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              snapshot.error.toString(),
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _refreshData,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final listBooking = snapshot.data ?? [];

                  if (listBooking.isEmpty) {
                    return ListView(
                      children: [
                        SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.inbox_outlined, size: 64, color: Colors.grey.shade300),
                              const SizedBox(height: 12),
                              Text(
                                'Belum ada permohonan booking',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _selectedFilter == 'Semua'
                                    ? 'Belum ada calon penghuni yang mengajukan sewa.'
                                    : 'Tidak ada booking dengan status "$_selectedFilter".',
                                style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: listBooking.length,
                    itemBuilder: (context, index) {
                      final booking = listBooking[index];
                      return _buildBookingCard(booking);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    final filters = ['Semua', 'Pending', 'Disetujui', 'Selesai', 'Ditolak'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.white,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: filters.map((filter) {
            final isSelected = _selectedFilter == filter;
            return Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: FilterChip(
                label: Text(filter),
                selected: isSelected,
                selectedColor: Colors.blue.shade100,
                checkmarkColor: Colors.blue.shade800,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.blue.shade900 : Colors.grey.shade700,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
                onSelected: (selected) {
                  if (selected) {
                    setState(() => _selectedFilter = filter);
                    _refreshData();
                  }
                },
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildBookingCard(BookingModel booking) {
    final bool isPending = booking.isPending;
    final bool isDisetujui = booking.isDisetujui;
    final bool isDitolak = booking.isDitolak;
    final bool isSelesai = booking.isSelesai;
    final bool isBusy = _processingBookingId == booking.id;

    Color badgeBg;
    Color badgeText;
    IconData badgeIcon;

    if (isDisetujui) {
      badgeBg = Colors.green.shade50;
      badgeText = Colors.green.shade700;
      badgeIcon = Icons.check_circle_outline;
    } else if (isSelesai) {
      badgeBg = Colors.blue.shade50;
      badgeText = Colors.blue.shade700;
      badgeIcon = Icons.logout_rounded;
    } else if (isDitolak) {
      badgeBg = Colors.red.shade50;
      badgeText = Colors.red.shade700;
      badgeIcon = Icons.cancel_outlined;
    } else {
      badgeBg = Colors.orange.shade50;
      badgeText = Colors.orange.shade800;
      badgeIcon = Icons.schedule;
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    booking.nama,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: badgeText.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(badgeIcon, size: 14, color: badgeText),
                      const SizedBox(width: 4),
                      Text(
                        booking.statusLabel,
                        style: TextStyle(
                          color: badgeText,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  _buildDetailRow(
                    icon: Icons.meeting_room_outlined,
                    label: 'Kamar',
                    value: booking.nomorKamar != null
                        ? 'Kamar ${booking.nomorKamar}'
                        : 'ID: ${booking.kamarId}',
                    isBold: true,
                  ),
                  const Divider(height: 12),
                  _buildDetailRow(
                    icon: Icons.phone_outlined,
                    label: 'No. HP',
                    value: booking.noHp,
                  ),
                  const Divider(height: 12),
                  _buildDetailRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Rencana Masuk',
                    value: booking.tanggalMasukFormatted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 38,
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.green.shade700,
                  side: BorderSide(color: Colors.green.shade600),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  WaHelper.bukaWhatsApp(
                    context,
                    nomor: booking.noHp,
                    pesan: _getPesanWaForBooking(booking),
                  );
                },
                icon: const Icon(Icons.chat_outlined, size: 16),
                label: const Text(
                  'WhatsApp Penyewa',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ),
            if (isPending) ...[
              const SizedBox(height: 10),
              if (isBusy)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: () => _konfirmasiTolak(booking),
                        icon: const Icon(Icons.close, size: 18),
                        label: const Text('Tolak'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade700,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: () => _konfirmasiSetujui(booking),
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Setujui'),
                      ),
                    ),
                  ],
                ),
            ],
            if (isDisetujui) ...[
              const SizedBox(height: 10),
              if (isBusy)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.teal.shade700,
                          side: BorderSide(color: Colors.teal.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: () => _konfirmasiPindahKamar(booking),
                        icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                        label: const Text('Pindah Kamar'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue.shade700,
                          side: BorderSide(color: Colors.blue.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: () => _konfirmasiCheckout(booking),
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Check-out'),
                      ),
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    bool isBold = false,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.blue.shade700),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}
