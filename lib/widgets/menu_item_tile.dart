import 'package:flutter/material.dart';

import '../models/menu_item.dart';
import 'restaurant_layout.dart';

/// Padanan item_menu.xml / item_drinks.xml + MenuAdapter / DrinksAdapter.
/// Mendukung fitur tambah (+) dan kurang (-) pemesanan.
class MenuItemTile extends StatelessWidget {
  const MenuItemTile({
    super.key,
    required this.item,
    this.quantity = 0,
    this.isDrink = false,
    this.onAdd,
    this.onRemove,
  });

  final MenuItem item;
  final bool isDrink;
  final int quantity;
  final VoidCallback? onAdd;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return DiningCard(
        image: item.imagePath,
        photo: item.photo,
        placeholderIcon: Icons.image_outlined,
        showFullPhoto: isDrink,
        title: item.name,
        detail: item.price,
        action: quantity == 0
            ? FilledButton.tonalIcon(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: const Text('Tambah'))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton.outlined(
                    tooltip: 'Kurangi jumlah',
                    onPressed: onRemove,
                    icon: const Icon(Icons.remove)),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text('$quantity')),
                IconButton.filled(
                    tooltip: 'Tambah jumlah',
                    onPressed: onAdd,
                    icon: const Icon(Icons.add)),
              ]));
  }
}
