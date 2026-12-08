import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/menu_item.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/ui.dart';
import '../../widgets/reservation_photo.dart';
import '../../widgets/restaurant_layout.dart';
import 'admin_list_page.dart';

/// Padanan MenuListScreen & DrinksScreen pelanggan yang disesuaikan untuk Admin.
/// Menggunakan model UI, tata letak MenuItemTile, dan pewarnaan yang sama persis dengan pelanggan.
class AdminMenuScreen extends StatefulWidget {
  const AdminMenuScreen({super.key});

  @override
  State<AdminMenuScreen> createState() => _AdminMenuScreenState();
}

class _AdminMenuScreenState extends State<AdminMenuScreen> {
  final _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

  String _selectedCategory = 'Semua';
  String _searchQuery = '';
  bool _loading = true;
  bool _loadFailed = false;
  List<Map<String, dynamic>> _menuList = [];

  @override
  void initState() {
    super.initState();
    _loadMenu();
  }

  Future<void> _loadMenu() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.fetchMenu(reportError: true);
      if (!mounted) return;
      setState(() {
        _menuList = data;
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

  List<Map<String, dynamic>> get _filteredMenu {
    final query = _searchQuery.trim().toLowerCase();
    return _menuList.where((item) {
      final category = item['kategori']?.toString().toLowerCase();
      return (_selectedCategory == 'Semua' ||
              category == _selectedCategory.toLowerCase()) &&
          (item['nama'] ?? '').toString().toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _showAddEditDialog({Map<String, dynamic>? item}) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _MenuEditor(item: item),
    );
    if (saved != true || !mounted) return;
    showMessage(
        context,
        item == null
            ? 'Menu berhasil ditambahkan'
            : 'Menu berhasil diperbarui');
    await _loadMenu();
  }

  Future<void> _deleteMenu(Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Hapus Menu'),
        content: Text('Yakin ingin menghapus menu "${item['nama']}"?'),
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
      final ok = await ApiService.deleteMenu(item['id'] as int);
      if (!mounted) return;
      if (ok) {
        showMessage(context, 'Menu berhasil dihapus');
        _loadMenu();
      } else {
        showMessage(context, 'Gagal menghapus menu');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filteredMenu;
    return AdminListPage(
      title: 'Daftar Menu Restoran',
      action: FilledButton.icon(
        onPressed: () => _showAddEditDialog(),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Tambah Menu'),
      ),
      onRefresh: _loadMenu,
      loading: _loading,
      loadFailed: _loadFailed,
      itemCount: rows.length,
      itemBuilder: (_, index) => _menuRow(rows[index]),
      emptyMessage: 'Tidak ada menu yang sesuai.',
      controls: [
        CatalogSearch(
          hint: 'Cari makanan atau minuman',
          onChanged: (value) => setState(() => _searchQuery = value),
        ),
        CatalogFilters(
          options: const ['Semua', 'Makanan', 'Minuman'],
          selected: _selectedCategory,
          onSelect: (value) => setState(() => _selectedCategory = value),
        ),
      ],
    );
  }

  Widget _menuRow(Map<String, dynamic> item) {
    final category = (item['kategori'] ?? '').toString();
    final price = num.tryParse(item['harga'].toString()) ?? 0;
    return Card(
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 110,
              child: ReservationPhoto(
                item['gambar']?.toString(),
                bytes: MenuItem.photoFrom(item),
                placeholderIcon: Icons.image_outlined,
                aspectRatio: 4 / 3,
                radius: 6,
                fit: category.toLowerCase() == 'minuman'
                    ? BoxFit.contain
                    : BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text((item['nama'] ?? 'Menu').toString(),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  Text(_currency.format(price),
                      style: const TextStyle(color: AppColors.textMuted)),
                  Text(category.toUpperCase(),
                      style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                  Wrap(
                    children: [
                      TextButton(
                          onPressed: () => _showAddEditDialog(item: item),
                          child: const Text('Edit')),
                      TextButton(
                        onPressed: () => _deleteMenu(item),
                        style: TextButton.styleFrom(
                            foregroundColor: AppColors.cancel),
                        child: const Text('Hapus'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuEditor extends StatefulWidget {
  const _MenuEditor({this.item});

  final Map<String, dynamic>? item;

  @override
  State<_MenuEditor> createState() => _MenuEditorState();
}

class _MenuEditorState extends State<_MenuEditor> {
  late final _name =
      TextEditingController(text: widget.item?['nama']?.toString());
  late final _price =
      TextEditingController(text: widget.item?['harga']?.toString());
  late String _category =
      widget.item?['kategori']?.toString().toLowerCase() == 'minuman'
          ? 'minuman'
          : 'makanan';
  final _picker = ImagePicker();
  Uint8List? _chosenPhoto;
  String? _filename;
  String? _error;
  bool _picking = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _browse() async {
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 78,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      if (await file.length() > ApiService.maxMenuPhotoBytes) {
        if (mounted) setState(() => _error = 'Ukuran foto maksimal 700 KB.');
        return;
      }
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 64);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
      if (!mounted) return;
      setState(() {
        _chosenPhoto = bytes;
        _filename = file.name;
      });
    } catch (_) {
      if (mounted) {
        setState(() =>
            _error = 'Foto tidak bisa dibuka. Pilih JPG, PNG, atau WebP.');
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final price = int.tryParse(_price.text.trim());
    if (name.isEmpty || price == null || price <= 0) {
      setState(() => _error = 'Isi nama dan harga menu yang valid.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    final item = widget.item;
    final saved = item == null
        ? await ApiService.addMenu(
            nama: name, kategori: _category, harga: price, foto: _chosenPhoto)
        : await ApiService.updateMenu(
            id: item['id'] as int,
            nama: name,
            kategori: _category,
            harga: price,
            foto: _chosenPhoto);
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _saving = false;
      _error = 'Gagal menyimpan menu. Coba lagi.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final busy = _saving || _picking;
    final oldItem = widget.item;
    final asset = oldItem?['gambar']?.toString();
    final photo =
        _chosenPhoto ?? (oldItem == null ? null : MenuItem.photoFrom(oldItem));

    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: Text(
            oldItem == null ? 'Tambah Menu Restoran' : 'Edit Menu Restoran'),
        content: SizedBox(
          width: 390,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                TextField(
                  controller: _name,
                  enabled: !_saving,
                  decoration: const InputDecoration(labelText: 'Nama menu'),
                ),
                TextField(
                  controller: _price,
                  enabled: !_saving,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Harga (Rp)'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: const [
                    DropdownMenuItem(value: 'makanan', child: Text('Makanan')),
                    DropdownMenuItem(value: 'minuman', child: Text('Minuman')),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) setState(() => _category = value);
                        },
                ),
                if (photo != null || (asset?.isNotEmpty ?? false))
                  ReservationPhoto(asset,
                      bytes: photo, placeholderIcon: Icons.image_outlined),
                OutlinedButton.icon(
                  onPressed: busy ? null : _browse,
                  icon: const Icon(Icons.upload_file),
                  label: Text(_picking ? 'Membuka foto…' : 'Pilih File Foto'),
                ),
                Text(_filename ?? 'JPG, PNG, atau WebP · Maksimal 700 KB',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textMuted)),
                if (_error case final message?)
                  Text(message,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: busy ? null : _save,
            child: Text(_saving
                ? 'Menyimpan…'
                : oldItem == null
                    ? 'Tambah'
                    : 'Simpan'),
          ),
        ],
      ),
    );
  }
}
