// lib/features/kamar/screens/form_kamar_screen.dart

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/kamar_model.dart';
import '../services/kamar_service.dart';
import '../utils/fasilitas_helper.dart';

// Helper class sederhana untuk menampung foto baru terpilih
class _FotoBaruItem {
  final Uint8List bytes;
  final String fileName;
  _FotoBaruItem({required this.bytes, required this.fileName});
}

class FormKamarScreen extends StatefulWidget {
  /// Jika kamar bernilai null -> Mode Tambah Kamar Baru
  /// Jika kamar terisi -> Mode Edit Kamar yang sudah ada
  final KamarModel? kamar;

  const FormKamarScreen({
    super.key,
    this.kamar,
  });

  @override
  State<FormKamarScreen> createState() => _FormKamarScreenState();
}

class _FormKamarScreenState extends State<FormKamarScreen> {
  final _formKey = GlobalKey<FormState>();
  final KamarService _kamarService = KamarService();
  final ImagePicker _imagePicker = ImagePicker();

  // Controller form input
  late TextEditingController _nomorController;
  late TextEditingController _hargaController;
  late TextEditingController _deskripsiController;

  // Status kamar default
  String _status = 'kosong';

  // State fasilitas kamar (Multi-select)
  List<String> _selectedFasilitas = [];
  // Daftar fasilitas kustom yang ditambahkan sendiri oleh user
  final List<ItemFasilitas> _customFasilitas = [];

  // State banyak foto kamar:
  // 1. Foto lama dari database (URL)
  List<String> _existingFotoUrls = [];
  // 2. Foto baru yang dipilih dari galeri (Bytes & nama)
  final List<_FotoBaruItem> _newPhotos = [];

  // State denah ruangan:
  String? _existingDenahUrl;
  Uint8List? _newDenahBytes;
  String? _newDenahFileName;

  // Status proses simpan / upload
  bool _isSaving = false;

  bool get isEditMode => widget.kamar != null;

  @override
  void initState() {
    super.initState();
    final k = widget.kamar;
    _nomorController = TextEditingController(text: k?.nomor ?? '');
    _hargaController = TextEditingController(text: k != null ? k.harga.toString() : '');
    _deskripsiController = TextEditingController(text: k?.deskripsi ?? '');
    _status = k?.status.toLowerCase() ?? 'kosong';

    if (k != null) {
      _existingFotoUrls = List<String>.from(k.fotoUrls);
      _existingDenahUrl = k.denahUrl;
      _selectedFasilitas = List<String>.from(k.fasilitas);

      // Pada mode edit: jika ada fasilitas lama yang tidak ada di daftar preset, masukkan ke custom list
      final presetNames = FasilitasHelper.daftarPreset
          .map((item) => item.nama.trim().toLowerCase())
          .toSet();

      for (final fas in k.fasilitas) {
        final clean = fas.trim();
        if (clean.isNotEmpty && !presetNames.contains(clean.toLowerCase())) {
          _customFasilitas.add(
            ItemFasilitas(
              nama: clean,
              icon: FasilitasHelper.iconUntukFasilitas(clean),
            ),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _nomorController.dispose();
    _hargaController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  // Memilih BANYAK foto kamar sekaligus tanpa batas jumlah
  Future<void> _pickMultipleImages() async {
    try {
      final List<XFile> pickedList = await _imagePicker.pickMultiImage(
        imageQuality: 85,
      );

      if (pickedList.isNotEmpty) {
        for (final xfile in pickedList) {
          final bytes = await xfile.readAsBytes();
          _newPhotos.add(_FotoBaruItem(bytes: bytes, fileName: xfile.name));
        }
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memilih banyak foto: $e')),
        );
      }
    }
  }

  // Memilih 1 gambar untuk denah ruangan
  Future<void> _pickDenahImage() async {
    try {
      final XFile? file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (file != null) {
        final bytes = await file.readAsBytes();
        setState(() {
          _newDenahBytes = bytes;
          _newDenahFileName = file.name;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memilih denah: $e')),
        );
      }
    }
  }

  // Hapus denah ruangan
  void _clearDenah() {
    setState(() {
      _newDenahBytes = null;
      _newDenahFileName = null;
      _existingDenahUrl = null;
    });
  }

  // Membuka modal bottom sheet untuk memilih fasilitas multi-select
  void _openFasilitasPicker() {
    final TextEditingController customInputController = TextEditingController();

    // Salin pilihan saat ini agar bisa dibatalkan jika pengguna menutup tanpa konfirmasi
    List<String> tempSelected = List<String>.from(_selectedFasilitas);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            // Gabungkan daftar preset bawaan dengan fasilitas kustom yang telah dibuat
            final allItems = [
              ...FasilitasHelper.daftarPreset,
              ..._customFasilitas,
            ];

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom,
              ),
              child: SizedBox(
                height: MediaQuery.of(modalCtx).size.height * 0.78,
                child: Column(
                  children: [
                    // Handle Bar Atas
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Header Modal
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Pilih Fasilitas Kamar',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${tempSelected.length} fasilitas dipilih',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.blue.shade700,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _selectedFasilitas = List<String>.from(tempSelected);
                              });
                              Navigator.pop(modalCtx);
                            },
                            child: const Text(
                              'Selesai',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Divider(height: 16),

                    // Input Tambah Fasilitas Kustom Lainnya
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: customInputController,
                              style: const TextStyle(fontSize: 13, color: Colors.black87),
                              decoration: InputDecoration(
                                hintText: 'Tambah fasilitas lainnya...',
                                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                                prefixIcon: Icon(Icons.add_circle_outline, size: 18, color: Colors.blue.shade700),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                filled: true,
                                fillColor: Colors.grey.shade100,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onSubmitted: (value) {
                                final text = value.trim();
                                if (text.isNotEmpty) {
                                  // Cek apakah sudah ada di tempSelected
                                  if (!tempSelected.any((s) => s.toLowerCase() == text.toLowerCase())) {
                                    final newItem = ItemFasilitas(
                                      nama: text,
                                      icon: FasilitasHelper.iconUntukFasilitas(text),
                                    );
                                    setModalState(() {
                                      _customFasilitas.add(newItem);
                                      tempSelected.add(text);
                                      customInputController.clear();
                                    });
                                  }
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade700,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: () {
                              final text = customInputController.text.trim();
                              if (text.isNotEmpty) {
                                if (!tempSelected.any((s) => s.toLowerCase() == text.toLowerCase())) {
                                  final newItem = ItemFasilitas(
                                    nama: text,
                                    icon: FasilitasHelper.iconUntukFasilitas(text),
                                  );
                                  setModalState(() {
                                    _customFasilitas.add(newItem);
                                    tempSelected.add(text);
                                    customInputController.clear();
                                  });
                                } else {
                                  customInputController.clear();
                                }
                              }
                            },
                            child: const Text('Tambah'),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 6),

                    // Daftar Preset Fasilitas dengan Icon & Checkbox
                    Expanded(
                      child: ListView.builder(
                        itemCount: allItems.length,
                        itemBuilder: (context, index) {
                          final item = allItems[index];
                          final isChecked = tempSelected.any(
                            (selected) => selected.toLowerCase() == item.nama.toLowerCase(),
                          );

                          return CheckboxListTile(
                            value: isChecked,
                            activeColor: Colors.blue.shade700,
                            checkColor: Colors.white,
                            secondary: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: isChecked ? Colors.blue.shade50 : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                item.icon,
                                size: 20,
                                color: isChecked ? Colors.blue.shade800 : Colors.grey.shade700,
                              ),
                            ),
                            title: Text(
                              item.nama,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isChecked ? FontWeight.bold : FontWeight.w500,
                                color: isChecked ? Colors.blue.shade900 : Colors.black87,
                              ),
                            ),
                            onChanged: (bool? value) {
                              setModalState(() {
                                if (value == true) {
                                  if (!tempSelected.any((s) => s.toLowerCase() == item.nama.toLowerCase())) {
                                    tempSelected.add(item.nama);
                                  }
                                } else {
                                  tempSelected.removeWhere(
                                    (s) => s.toLowerCase() == item.nama.toLowerCase(),
                                  );
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),

                    // Tombol Konfirmasi Bawah
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue.shade700,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              setState(() {
                                _selectedFasilitas = List<String>.from(tempSelected);
                              });
                              Navigator.pop(modalCtx);
                            },
                            child: Text(
                              'Gunakan (${tempSelected.length}) Fasilitas Terpilih',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Submit form untuk Tambah atau Edit
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      // 1. Upload semua foto baru ke Supabase Storage jika ada
      List<String> uploadedNewFotoUrls = [];
      if (_newPhotos.isNotEmpty) {
        final listBytes = _newPhotos.map((item) => item.bytes).toList();
        final listNames = _newPhotos.map((item) => item.fileName).toList();
        uploadedNewFotoUrls = await _kamarService.uploadBanyakFotoKamar(
          listBytes: listBytes,
          listFileNames: listNames,
        );
      }

      // Gabungkan foto lama yang tidak dihapus + foto baru yang diupload
      final List<String> finalFotoUrls = [
        ..._existingFotoUrls,
        ...uploadedNewFotoUrls,
      ];

      // 2. Upload denah ruangan jika ada gambar denah baru
      String? finalDenahUrl = _existingDenahUrl;
      if (_newDenahBytes != null) {
        finalDenahUrl = await _kamarService.uploadDenahKamar(
          bytes: _newDenahBytes!,
          fileName: _newDenahFileName ?? 'denah_kamar.jpg',
        );
      }

      final hargaInt = int.parse(_hargaController.text.trim());
      final nomorStr = _nomorController.text.trim();
      final deskripsiStr = _deskripsiController.text.trim();

      if (isEditMode) {
        // Mode Update
        await _kamarService.updateKamar(
          id: widget.kamar!.id,
          nomor: nomorStr,
          harga: hargaInt,
          deskripsi: deskripsiStr.isNotEmpty ? deskripsiStr : null,
          fasilitas: _selectedFasilitas,
          fotoUrls: finalFotoUrls,
          denahUrl: finalDenahUrl,
          status: _status,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Kamar $nomorStr berhasil diperbarui'),
              backgroundColor: Colors.green.shade700,
            ),
          );
        }
      } else {
        // Mode Tambah Baru
        await _kamarService.tambahKamar(
          nomor: nomorStr,
          harga: hargaInt,
          deskripsi: deskripsiStr.isNotEmpty ? deskripsiStr : null,
          fasilitas: _selectedFasilitas,
          fotoUrls: finalFotoUrls,
          denahUrl: finalDenahUrl,
          status: _status,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Kamar $nomorStr berhasil ditambahkan'),
              backgroundColor: Colors.green.shade700,
            ),
          );
        }
      }

      // Kembali ke layar sebelumnya dengan nilai true agar daftar refresh
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Terjadi kesalahan: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = isEditMode ? 'Edit Kamar ${widget.kamar!.nomor}' : 'Tambah Kamar Baru';

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bagian 1: Upload Banyak Foto Kamar
              _buildBanyakFotoSection(),

              const SizedBox(height: 16),

              // Bagian 2: Upload Denah Ruangan (Terpisah)
              _buildDenahRuanganSection(),

              const SizedBox(height: 16),

              // Bagian 3: Input Data Kamar
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Informasi Kamar',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Nomor Kamar
                    TextFormField(
                      controller: _nomorController,
                      decoration: const InputDecoration(
                        labelText: 'Nomor Kamar *',
                        hintText: 'Contoh: 101, 202, A1',
                        prefixIcon: Icon(Icons.meeting_room_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Nomor kamar wajib diisi';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Harga Sewa Bulanan
                    TextFormField(
                      controller: _hargaController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Harga Sewa per Bulan (Rp) *',
                        hintText: 'Contoh: 1500000',
                        prefixIcon: Icon(Icons.payments_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Harga sewa wajib diisi';
                        }
                        final parsed = int.tryParse(value.trim());
                        if (parsed == null || parsed <= 0) {
                          return 'Masukkan angka harga yang valid';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    // Status Ketersediaan Kamar
                    DropdownButtonFormField<String>(
                      value: _status,
                      decoration: const InputDecoration(
                        labelText: 'Status Kamar',
                        prefixIcon: Icon(Icons.info_outline),
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'kosong',
                          child: Text('Kosong (Tersedia untuk disewa)'),
                        ),
                        DropdownMenuItem(
                          value: 'terisi',
                          child: Text('Terisi (Sudah ada penghuni)'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _status = value);
                        }
                      },
                    ),

                    const SizedBox(height: 16),

                    // Field Fasilitas Kamar Bergaya Dropdown (Multi-Select)
                    _buildFasilitasDropdownField(),

                    const SizedBox(height: 16),

                    // Deskripsi Tambahan
                    TextFormField(
                      controller: _deskripsiController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi Kamar (Opsional)',
                        hintText: 'Tuliskan catatan detail mengenai kamar...',
                        prefixIcon: Icon(Icons.description_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Tombol Simpan
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _isSaving ? null : _submitForm,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(isEditMode ? Icons.save_outlined : Icons.add_circle_outline),
                  label: Text(
                    _isSaving
                        ? 'Menyimpan...'
                        : (isEditMode ? 'Simpan Perubahan' : 'Tambah Kamar'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget Field Bergaya Dropdown untuk Fasilitas Kamar dengan Tampilan Chip Ber-Icon
  Widget _buildFasilitasDropdownField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: _openFasilitasPicker,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.grey.shade400),
            ),
            child: Row(
              children: [
                Icon(Icons.checklist_rtl_outlined, color: Colors.grey.shade600, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fasilitas Kamar',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _selectedFasilitas.isEmpty
                            ? 'Ketuk untuk memilih fasilitas...'
                            : '${_selectedFasilitas.length} fasilitas dipilih',
                        style: TextStyle(
                          fontSize: 14,
                          color: _selectedFasilitas.isEmpty ? Colors.grey.shade500 : Colors.black87,
                          fontWeight: _selectedFasilitas.isEmpty ? FontWeight.normal : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_drop_down, color: Colors.grey.shade700),
              ],
            ),
          ),
        ),

        // Preview Chip Fasilitas Terpilih dengan Tombol Hapus (x)
        if (_selectedFasilitas.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _selectedFasilitas.map((fasilitas) {
              final iconData = FasilitasHelper.iconUntukFasilitas(fasilitas);
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(iconData, size: 15, color: Colors.blue.shade800),
                    const SizedBox(width: 6),
                    Text(
                      fasilitas,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.blue.shade900,
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedFasilitas.remove(fasilitas);
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade100,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close,
                          size: 12,
                          color: Colors.blue.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  // Bagian Upload & Grid Preview Banyak Foto Kamar
  Widget _buildBanyakFotoSection() {
    final totalPhotos = _existingFotoUrls.length + _newPhotos.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Foto Kamar',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              Text(
                '$totalPhotos Foto',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.blue.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Pilih banyak foto dari galeri tanpa batas. Foto pertama otomatis menjadi foto sampul.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 12),

          // Tombol Pilih Banyak Foto
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.blue.shade700,
              side: BorderSide(color: Colors.blue.shade300),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            onPressed: _pickMultipleImages,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: const Text('Pilih Foto dari Galeri (Multi-Select)'),
          ),

          const SizedBox(height: 14),

          // Grid Preview Foto
          if (totalPhotos == 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
              ),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.photo_library_outlined, size: 36, color: Colors.grey.shade400),
                    const SizedBox(height: 6),
                    Text(
                      'Belum ada foto yang dipilih',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                // 1. Tampilkan Foto Lama
                for (int i = 0; i < _existingFotoUrls.length; i++)
                  _buildPhotoTile(
                    isFirst: i == 0,
                    imageWidget: Image.network(
                      _existingFotoUrls[i],
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          Container(color: Colors.grey.shade200),
                    ),
                    onDelete: () {
                      setState(() {
                        _existingFotoUrls.removeAt(i);
                      });
                    },
                  ),

                // 2. Tampilkan Foto Baru Terpilih
                for (int j = 0; j < _newPhotos.length; j++)
                  _buildPhotoTile(
                    isFirst: _existingFotoUrls.isEmpty && j == 0,
                    imageWidget: Image.memory(
                      _newPhotos[j].bytes,
                      fit: BoxFit.cover,
                    ),
                    onDelete: () {
                      setState(() {
                        _newPhotos.removeAt(j);
                      });
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }

  // Kotak preview foto satuan dalam grid
  Widget _buildPhotoTile({
    required bool isFirst,
    required Widget imageWidget,
    required VoidCallback onDelete,
  }) {
    return Container(
      width: 95,
      height: 95,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isFirst ? Colors.blue.shade600 : Colors.grey.shade300,
          width: isFirst ? 2 : 1,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: imageWidget,
          ),
          // Badge "Sampul" di foto pertama
          if (isFirst)
            Positioned(
              top: 4,
              left: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blue.shade700,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'Sampul',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          // Tombol Hapus Foto
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onDelete,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.close,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Bagian Upload & Preview Denah Ruangan (Terpisah)
  Widget _buildDenahRuanganSection() {
    final bool hasNewDenah = _newDenahBytes != null;
    final bool hasExistingDenah = _existingDenahUrl != null && _existingDenahUrl!.isNotEmpty;
    final bool hasDenah = hasNewDenah || hasExistingDenah;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Denah Ruangan',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              if (hasDenah)
                Text(
                  'Denah Terpasang',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.green.shade700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Unggah 1 gambar denah atau sketsa tata letak kamar (opsional).',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 12),

          if (hasDenah)
            Stack(
              alignment: Alignment.topRight,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: hasNewDenah
                        ? Image.memory(
                            _newDenahBytes!,
                            fit: BoxFit.contain,
                          )
                        : Image.network(
                            _existingDenahUrl!,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(color: Colors.grey.shade200),
                          ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.black.withValues(alpha: 0.7),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          textStyle: const TextStyle(fontSize: 11),
                        ),
                        onPressed: _pickDenahImage,
                        icon: const Icon(Icons.change_circle_outlined, size: 16),
                        label: const Text('Ganti Denah'),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.red.withValues(alpha: 0.8),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.delete_outline, size: 16),
                        tooltip: 'Hapus denah',
                        onPressed: _clearDenah,
                      ),
                    ],
                  ),
                ),
              ],
            )
          else
            InkWell(
              onTap: _pickDenahImage,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                height: 110,
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.map_outlined, size: 36, color: Colors.blue.shade600),
                      const SizedBox(height: 6),
                      Text(
                        'Pilih Gambar Denah Ruangan',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
