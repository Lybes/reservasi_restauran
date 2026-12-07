import '../../widgets/restaurant_layout.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/ui.dart';

/// Padanan daftar ruangan pelanggan yang disesuaikan untuk Admin.
/// Menggunakan model UI RoomCard yang identik dengan Beranda pelanggan.
class AdminRuanganScreen extends StatefulWidget {
  const AdminRuanganScreen({super.key});

  @override
  State<AdminRuanganScreen> createState() => _AdminRuanganScreenState();
}

class _AdminRuanganScreenState extends State<AdminRuanganScreen> {
  final _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

  String _searchQuery = "";
  bool _loading = true;
  List<Map<String, dynamic>> _rooms = [];

  static const _roomImages = [
    'indoor.png',
    'outdoor.png',
    'vvip.png',
  ];

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  Future<void> _loadRooms() async {
    setState(() => _loading = true);
    final data = await ApiService.fetchRooms();
    if (!mounted) return;
    setState(() {
      _rooms = data;
      _loading = false;
    });
  }

  Future<void> _showAddEditDialog({Map<String, dynamic>? room}) async {
    final isEditing = room != null;
    final nameCtrl =
        TextEditingController(text: room?['nama_ruangan']?.toString() ?? '');
    final capCtrl =
        TextEditingController(text: room?['kapasitas']?.toString() ?? '');
    final priceCtrl =
        TextEditingController(text: room?['harga_per_jam']?.toString() ?? '');
    final descCtrl =
        TextEditingController(text: room?['deskripsi']?.toString() ?? '');
    String selectedImage = room?['gambar']?.toString() ?? 'indoor.png';
    if (!_roomImages.contains(selectedImage)) {
      selectedImage = 'indoor.png';
    }

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            title: Text(
              isEditing ? 'Edit Ruangan Restoran' : 'Tambah Ruangan Restoran',
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textDark),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Nama Ruangan*',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: nameCtrl,
                    style: const TextStyle(color: AppColors.textDark),
                    decoration: InputDecoration(
                      hintText: 'Contoh: VIP Rooftop',
                      filled: true,
                      fillColor: AppColors.fieldBg,
                      isDense: true,
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Kapasitas*',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 13)),
                            const SizedBox(height: 4),
                            TextField(
                              controller: capCtrl,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(color: AppColors.textDark),
                              decoration: InputDecoration(
                                hintText: 'Pelanggan',
                                filled: true,
                                fillColor: AppColors.fieldBg,
                                isDense: true,
                                contentPadding: const EdgeInsets.all(12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Harga/Jam (Rp)*',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 13)),
                            const SizedBox(height: 4),
                            TextField(
                              controller: priceCtrl,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(color: AppColors.textDark),
                              decoration: InputDecoration(
                                hintText: '50000',
                                filled: true,
                                fillColor: AppColors.fieldBg,
                                isDense: true,
                                contentPadding: const EdgeInsets.all(12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text('Foto Ruangan',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  DropdownButtonFormField<String>(
                    initialValue: selectedImage,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.fieldBg,
                      isDense: true,
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    items: _roomImages.map((img) {
                      return DropdownMenuItem(
                        value: img,
                        child: Text(img.replaceAll('.png', '').toUpperCase()),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedImage = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text('Deskripsi Ruangan',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    style: const TextStyle(color: AppColors.textDark),
                    decoration: InputDecoration(
                      hintText: 'Suasana, fasilitas, dan deskripsi ruangan...',
                      filled: true,
                      fillColor: AppColors.fieldBg,
                      isDense: true,
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal',
                    style: TextStyle(color: AppColors.textMuted)),
              ),
              FilledButton(
                onPressed: () {
                  final name = nameCtrl.text.trim();
                  final cap = int.tryParse(capCtrl.text.trim());
                  final price = int.tryParse(priceCtrl.text.trim());
                  final desc = descCtrl.text.trim();

                  if (cap == null || cap <= 0 || price == null || price < 0) {
                    showMessage(dialogCtx,
                        'Masukkan kapasitas dan tarif ruangan yang valid.');
                    return;
                  }

                  if (name.isEmpty) {
                    showMessage(dialogCtx, 'Nama ruangan wajib diisi');
                    return;
                  }

                  Navigator.pop(ctx, {
                    'name': name,
                    'cap': cap,
                    'price': price,
                    'desc': desc,
                    'image': selectedImage,
                  });
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.button,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6)),
                ),
                child: Text(isEditing ? 'Simpan' : 'Tambah'),
              ),
            ],
          );
        },
      ),
    );

    if (result == null || !mounted) return;

    final name = result['name'] as String;
    final cap = result['cap'] as int;
    final price = result['price'] as int;
    final desc = result['desc'] as String;
    final img = result['image'] as String?;

    bool ok = false;
    if (isEditing) {
      ok = await ApiService.updateRoom(
        id: room['id'] as int,
        nama: name,
        kapasitas: cap,
        hargaPerJam: price,
        deskripsi: desc,
        gambar: img,
      );
    } else {
      ok = await ApiService.addRoom(
        nama: name,
        kapasitas: cap,
        hargaPerJam: price,
        deskripsi: desc,
        gambar: img,
      );
    }

    if (!mounted) return;
    if (ok) {
      showMessage(
          context,
          isEditing
              ? 'Ruangan berhasil diperbarui'
              : 'Ruangan berhasil ditambahkan');
      _loadRooms();
    } else {
      showMessage(context, 'Gagal menyimpan data ruangan');
    }
  }

  Future<void> _deleteRoom(Map<String, dynamic> room) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Hapus Ruangan'),
        content:
            Text('Yakin ingin menghapus ruangan "${room['nama_ruangan']}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.cancel),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final ok = await ApiService.deleteRoom(room['id'] as int);
      if (!mounted) return;
      if (ok) {
        showMessage(context, 'Ruangan berhasil dihapus');
        _loadRooms();
      } else {
        showMessage(context, 'Gagal menghapus ruangan');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rooms
        .where((row) => row['nama_ruangan']
            .toString()
            .toLowerCase()
            .contains(_searchQuery.toLowerCase()))
        .toList();
    return RestaurantPage(onRefresh: _loadRooms, children: [
      RestaurantBanner(
          title: 'Kelola ruangan',
          photo: 'outdoor.png',
          action: FilledButton.tonalIcon(
              onPressed: () => _showAddEditDialog(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah ruangan'))),
      const SizedBox(height: 20),
      CatalogSearch(
          hint: 'Cari nama ruangan',
          onChanged: (value) => setState(() => _searchQuery = value)),
      const SizedBox(height: 12),
      if (_loading)
        const Center(child: CircularProgressIndicator())
      else if (rows.isEmpty)
        const RestaurantEmpty('Tidak ada ruangan yang dapat ditampilkan.',
            Icons.table_restaurant_outlined)
      else
        CatalogWrap(children: [
          for (final row in rows)
            DiningCard(
                image: 'assets/images/${row['gambar'] ?? ''}',
                title: row['nama_ruangan'].toString(),
                detail:
                    '${row['kapasitas']} pelanggan  /  ${_currency.format(num.parse(row['harga_per_jam'].toString()))} per jam',
                description: row['deskripsi']?.toString() ?? '',
                action: Row(children: [
                  OutlinedButton.icon(
                      onPressed: () => _showAddEditDialog(room: row),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit')),
                  const Spacer(),
                  IconButton(
                      tooltip: 'Hapus ruangan',
                      onPressed: () => _deleteRoom(row),
                      icon: const Icon(Icons.delete_outline,
                          color: AppColors.cancel)),
                ])),
        ]),
    ]);
  }
}
