import '../../widgets/restaurant_layout.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/ui.dart';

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
  List<Map<String, dynamic>> _menuList = [];

  static const _availableImages = [
    'miegoreng.jpg',
    'chikenskin.jpg',
    'gorengan.jpg',
    'french.jpg',
    'calamary.jpg',
    'onion.jpg',
    'kentangkeju.jpg',
    'icegoreng.jpg',
    'cireng.jpg',
    'zaitunkayatoast.jpg',
    'zaitunfritte.jpg',
    'esteh.jpg',
    'tehtarik.jpg',
    'susutape.jpg',
    'blend.jpg',
    'kopikalcer.jpg',
    'kopisusu.jpg',
    'kopibutter.jpg',
    'juzmangga.jpg',
    'juzapel.jpg',
    'juzjambu.jpg',
    'juztimun.jpg',
  ];

  @override
  void initState() {
    super.initState();
    _loadMenu();
  }

  Future<void> _loadMenu() async {
    setState(() => _loading = true);
    final data = await ApiService.fetchMenu(
      kategori:
          _selectedCategory == 'Semua' ? null : _selectedCategory.toLowerCase(),
    );
    if (!mounted) return;
    setState(() {
      _menuList = data;
      _loading = false;
    });
  }

  List<Map<String, dynamic>> get _filteredMenu {
    if (_searchQuery.isEmpty) return _menuList;
    return _menuList
        .where((m) => (m['nama'] ?? '')
            .toString()
            .toLowerCase()
            .contains(_searchQuery.toLowerCase()))
        .toList();
  }

  Future<void> _showAddEditDialog({Map<String, dynamic>? item}) async {
    final isEditing = item != null;
    final nameCtrl =
        TextEditingController(text: item?['nama']?.toString() ?? '');
    final priceCtrl =
        TextEditingController(text: item?['harga']?.toString() ?? '');
    String category = (item?['kategori'] ?? 'makanan').toString();
    String? selectedImage = item?['gambar']?.toString();
    if (selectedImage == null || !_availableImages.contains(selectedImage)) {
      selectedImage = category == 'makanan' ? 'chikenskin.jpg' : 'esteh.jpg';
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
              isEditing ? 'Edit Menu Restoran' : 'Tambah Menu Restoran',
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.textDark),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Nama Menu*',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: nameCtrl,
                    style: const TextStyle(color: AppColors.textDark),
                    decoration: InputDecoration(
                      hintText: 'Nama makanan/minuman',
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
                  const Text('Harga (Rp)*',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: AppColors.textDark),
                    decoration: InputDecoration(
                      hintText: 'Contoh: 15000',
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
                  const Text('Kategori',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  const SizedBox(height: 4),
                  DropdownButtonFormField<String>(
                    initialValue: category,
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
                    items: const [
                      DropdownMenuItem(
                          value: 'makanan', child: Text('Makanan')),
                      DropdownMenuItem(
                          value: 'minuman', child: Text('Minuman')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          category = val;
                          if (val == 'makanan' &&
                              !selectedImage!.contains('jpg')) {
                            selectedImage = 'chikenskin.jpg';
                          } else if (val == 'minuman' &&
                              selectedImage == 'chikenskin.jpg') {
                            selectedImage = 'esteh.jpg';
                          }
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text('Pilih Foto Menu',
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
                    items: _availableImages.map((img) {
                      return DropdownMenuItem(
                        value: img,
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: Image.asset(
                                'assets/images/$img',
                                width: 26,
                                height: 26,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    const Icon(Icons.fastfood, size: 20),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              img.replaceAll('.jpg', '').replaceAll('.png', ''),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (val) =>
                        setDialogState(() => selectedImage = val),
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
                  final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
                  if (name.isEmpty || price <= 0) {
                    showMessage(
                        dialogCtx, 'Nama dan harga harus diisi dengan benar');
                    return;
                  }

                  Navigator.pop(ctx, {
                    'name': name,
                    'price': price,
                    'category': category,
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
    final price = result['price'] as int;
    final cat = result['category'] as String;
    final img = result['image'] as String?;

    bool ok = false;
    if (isEditing) {
      final id = item['id'] as int;
      ok = await ApiService.updateMenu(
        id: id,
        nama: name,
        kategori: cat,
        harga: price,
        gambar: img,
      );
    } else {
      ok = await ApiService.addMenu(
        nama: name,
        kategori: cat,
        harga: price,
        gambar: img,
      );
    }

    if (!mounted) return;
    if (ok) {
      showMessage(context,
          isEditing ? 'Menu berhasil diperbarui' : 'Menu berhasil ditambahkan');
      _loadMenu();
    } else {
      showMessage(context, 'Gagal menyimpan data menu');
    }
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
    return RestaurantPage(onRefresh: _loadMenu, children: [
      RestaurantBanner(
          title: 'Kelola menu',
          photo: 'pizza.jpg',
          action: FilledButton.tonalIcon(
              onPressed: () => _showAddEditDialog(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah menu'))),
      const SizedBox(height: 20),
      CatalogSearch(
          hint: 'Cari makanan atau minuman',
          onChanged: (value) => setState(() => _searchQuery = value)),
      const SizedBox(height: 12),
      CatalogFilters(
          options: const ['Semua', 'Makanan', 'Minuman'],
          selected: _selectedCategory,
          onSelect: (value) {
            setState(() => _selectedCategory = value);
            _loadMenu();
          }),
      const SizedBox(height: 12),
      if (_loading)
        const Center(child: CircularProgressIndicator())
      else if (rows.isEmpty)
        const RestaurantEmpty(
            'Tidak ada menu yang dapat ditampilkan.', Icons.restaurant_menu)
      else
        CatalogWrap(children: [
          for (final row in rows)
            DiningCard(
                image: 'assets/images/${row['gambar'] ?? ''}',
                title: row['nama'].toString(),
                showFullPhoto: row['kategori'] == 'minuman',
                detail:
                    '${row['kategori']}  /  ${_currency.format(num.parse(row['harga'].toString()))}',
                action: Row(children: [
                  OutlinedButton.icon(
                      onPressed: () => _showAddEditDialog(item: row),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit')),
                  const Spacer(),
                  IconButton(
                      tooltip: 'Hapus menu',
                      onPressed: () => _deleteMenu(row),
                      icon: const Icon(Icons.delete_outline,
                          color: AppColors.cancel)),
                ])),
        ]),
    ]);
  }
}
