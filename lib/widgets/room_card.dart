import 'package:flutter/material.dart';

import '../models/room.dart';

import 'restaurant_layout.dart';
import 'package:intl/intl.dart';

/// Kartu ruangan di Beranda (Indoor / Outdoor / VVIP).
class RoomCard extends StatelessWidget {
  const RoomCard({super.key, required this.room, required this.onBook});

  final Room room;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final rate = room.hourlyRate;
    final price =
        NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    return DiningCard(
        image: room.imagePath,
        title: room.name,
        detail: [
          if (room.capacity != null) '${room.capacity} pelanggan',
          if (rate != null) '${price.format(rate)} per jam'
        ].join('  /  '),
        description: room.description,
        action: FilledButton.icon(
            onPressed: onBook,
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: const Text('Pesan ruangan')));
  }
}
