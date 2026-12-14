// lib/features/kamar/screens/daftar_kamar_screen.dart

import 'package:flutter/material.dart';
import '../models/kamar_model.dart';
import '../services/kamar_service.dart';
import '../widgets/kamar_card.dart';
import 'detail_kamar_screen.dart';
import 'form_kamar_screen.dart';
import 'kelola_booking_screen.dart';
import 'pengaturan_kos_screen.dart';

class DaftarKamarScreen extends StatefulWidget {
  final bool initialIsOwner;
  final String? kosId;

  const DaftarKamarScreen({
    super.key,
    this.initialIsOwner = false,
    this.kosId,
  });

  @override
  State<DaftarKamarScreen> createState() => _DaftarKamarScreenState();
}

class _DaftarKamarScreenState extends State<DaftarKamarScreen> {
  final KamarService _kamarService = KamarService();

  late final bool isOwner;
  String _selectedFilter = 'Semua';
  late Future<List<KamarModel>> _futureKamar;

  @override
  void initState() {
    super.initState();
    isOwner = widget.initialIsOwner;
    _refreshData();
  }

  void _refreshData() {
    setState(() {
      _futureKamar = _kamarService.getDaftarKamar(
        statusFilter: _selectedFilter == 'Semua' ? null : _selectedFilter,
        kosId: widget.kosId,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'Daftar Kamar Kos',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (isOwner)
            IconButton(
              icon: const Icon(Icons.receipt_long_outlined),
              tooltip: 'Kelola Booking Sewa',
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => KelolaBookingScreen(kosId: widget.kosId),
                  ),
                );
                _refreshData();
              },
            ),
          if (isOwner)
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Pengaturan & Info Kos',
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PengaturanKosScreen(kosId: widget.kosId),
                  ),
                );
              },
            ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                _refreshData();
                await _futureKamar;
              },
              child: FutureBuilder<List<KamarModel>>(
                future: _futureKamar,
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
                              'Gagal mengambil data kamar',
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

                  final listKamar = snapshot.data ?? [];

                  if (listKamar.isEmpty) {
                    return ListView(
                      children: [
                        SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.meeting_room_outlined, size: 64, color: Colors.grey.shade300),
                              const SizedBox(height: 12),
                              Text(
                                'Belum ada data kamar',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _selectedFilter == 'Semua'
                                    ? 'Tambahkan kamar pertama Anda.'
                                    : 'Tidak ada kamar dengan status "$_selectedFilter".',
                                style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: listKamar.length,
                    itemBuilder: (context, index) {
                      final kamar = listKamar[index];
                      return KamarCard(
                        kamar: kamar,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DetailKamarScreen(
                                kamar: kamar,
                                isOwner: isOwner,
                              ),
                            ),
                          );
                          _refreshData();
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: isOwner
          ? FloatingActionButton.extended(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const FormKamarScreen(),
                  ),
                );
                if (result == true) {
                  _refreshData();
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Kamar'),
            )
          : null,
    );
  }

  Widget _buildFilterBar() {
    final filters = ['Semua', 'Kosong', 'Terisi'];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.white,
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
                  setState(() {
                    _selectedFilter = filter;
                  });
                  _refreshData();
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}
