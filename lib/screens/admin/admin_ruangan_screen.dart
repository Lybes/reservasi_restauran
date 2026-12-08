import '../../widgets/restaurant_layout.dart';
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/ui.dart';
import 'admin_list_page.dart';
import 'admin_room_card.dart';

/// Padanan daftar ruangan pelanggan yang disesuaikan untuk Admin.
/// Menggunakan model UI RoomCard yang identik dengan Beranda pelanggan.
class AdminRuanganScreen extends StatefulWidget {
  const AdminRuanganScreen({super.key});

  @override
  State<AdminRuanganScreen> createState() => _AdminRuanganScreenState();
}

class _AdminRuanganScreenState extends State<AdminRuanganScreen> {
  String _searchQuery = "";
  bool _loading = true;
  bool _loadFailed = false;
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
    try {
      final data = await ApiService.fetchRooms(reportError: true);
      if (!mounted) return;
      setState(() {
        _rooms = data;
        _loading = false;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _showAddEditDialog({Map<String, dynamic>? room}) async {
    final isEditing = room != null;
    final nameCtrl =
        TextEditingController(text: room?['nama_ruangan']?.toString() ?? '');
    final capCtrl =
        TextEditingController(text: room?['kapasitas']?.toString() ?? '');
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
                  const Text('Kapasitas pelanggan*',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: capCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(hintText: 'Jumlah pelanggan'),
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
                  final desc = descCtrl.text.trim();

                  if (cap == null || cap <= 0) {
                    showMessage(
                        dialogCtx, 'Masukkan kapasitas ruangan yang valid.');
                    return;
                  }

                  if (name.isEmpty) {
                    showMessage(dialogCtx, 'Nama ruangan wajib diisi');
                    return;
                  }

                  Navigator.pop(ctx, {
                    'name': name,
                    'cap': cap,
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
    final desc = result['desc'] as String;
    final img = result['image'] as String?;

    bool ok = false;
    if (isEditing) {
      ok = await ApiService.updateRoom(
        id: room['id'] as int,
        nama: name,
        kapasitas: cap,
        deskripsi: desc,
        gambar: img,
      );
    } else {
      ok = await ApiService.addRoom(
        nama: name,
        kapasitas: cap,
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
    return AdminListPage(
      title: 'Kelola Ruangan & Meja',
      action: FilledButton.icon(
        onPressed: () => _showAddEditDialog(),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Ruangan'),
      ),
      onRefresh: _loadRooms,
      loading: _loading,
      loadFailed: _loadFailed,
      itemCount: rows.length,
      emptyMessage: 'Tidak ada ruangan yang sesuai.',
      controls: [
        CatalogSearch(
          hint: 'Cari nama ruangan',
          onChanged: (value) => setState(() => _searchQuery = value),
        ),
      ],
      itemBuilder: (_, index) {
        final room = rows[index];
        return AdminRoomCard(
          room: room,
          actions: [
            OutlinedButton.icon(
              onPressed: () => _showAddEditDialog(room: room),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Edit'),
            ),
            TextButton.icon(
              onPressed: () => _deleteRoom(room),
              style: TextButton.styleFrom(foregroundColor: AppColors.cancel),
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Hapus'),
            ),
          ],
        );
      },
    );
  }
}
