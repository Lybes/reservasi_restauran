import '../widgets/restaurant_layout.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/cart_store.dart';
import '../models/menu_item.dart';
import '../widgets/catalog_list.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../widgets/cart_crud_modal.dart';
import '../widgets/menu_item_tile.dart';

/// Padanan MenuListFragment pelanggan dengan katalog Makanan & Minuman.
/// Dilengkapi fitur Tambah (+) & Kurang (-) pemesanan, serta Modal Keranjang CRUD.
class MenuListScreen extends StatefulWidget {
  const MenuListScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<MenuListScreen> createState() => _MenuListScreenState();
}

class _MenuListScreenState extends State<MenuListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: 2, initialIndex: widget.initialTab, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _bukaModalKeranjang() async {
    final confirmed = await CartCrudModal.show(context);
    if (confirmed == true && mounted) {
      Navigator.pop(context, CartStore.instance.toSummaryString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CartStore.instance,
      builder: (context, _) {
        final cart = CartStore.instance;

        return Scaffold(
          backgroundColor: AppColors.pageBg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 1,
            shadowColor: Colors.black12,
            title: const Text(
              'Pilihan Menu Reservasi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Lihat keranjang',
                onPressed: _bukaModalKeranjang,
                icon: Badge.count(
                    count: cart.totalCount,
                    isLabelVisible: cart.isNotEmpty,
                    backgroundColor: AppColors.primary,
                    child: const Icon(Icons.shopping_cart_outlined)),
              ),
              const SizedBox(width: 8),
            ],
            bottom: TabBar(
              controller: _tabController,
              labelColor: AppColors.button,
              unselectedLabelColor: AppColors.textMuted,
              indicatorColor: AppColors.button,
              indicatorWeight: 3,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold),
              tabs: const [Tab(text: 'Makanan'), Tab(text: 'Minuman')],
            ),
          ),
          body: TabBarView(controller: _tabController, children: [
            for (final category in ['makanan', 'minuman'])
              CatalogList(
                  key: ValueKey(category),
                  load: () => ApiService.fetchMenu(
                      kategori: category, reportError: true),
                  empty: 'Belum ada $category.',
                  builder: (rows) => RestaurantPage(children: [
                        CatalogWrap(
                            children: rows.map((row) {
                          final item = MenuItem(
                              row['id'] as int,
                              row['nama'].toString(),
                              _currency
                                  .format(num.parse(row['harga'].toString())),
                              row['gambar']?.toString() ?? '',
                              photo: MenuItem.photoFrom(row));
                          return MenuItemTile(
                              item: item,
                              isDrink: category == 'minuman',
                              quantity: cart.getQuantity(item.id),
                              onAdd: () => cart.addItem(item),
                              onRemove: () => cart.decreaseItem(item));
                        }).toList()),
                      ])),
          ]),
        );
      },
    );
  }
}
