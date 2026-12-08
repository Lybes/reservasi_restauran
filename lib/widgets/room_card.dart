import 'package:flutter/material.dart';

import '../models/room.dart';
import '../models/reservation_policy.dart';

import 'restaurant_layout.dart';

/// Kartu ruangan di Beranda (Indoor / Outdoor / VVIP).
class RoomCard extends StatelessWidget {
  const RoomCard({super.key, required this.room, required this.onBook});

  final Room room;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    return DiningCard(
        image: room.imagePath,
        title: room.name,
        detail: [
          if (room.capacity != null) '${room.capacity} pelanggan',
          if (ReservationPolicy.isVvip(room.name, image: room.imagePath))
            'Minimum belanja Rp300.000'
          else if (ReservationPolicy.hasTableCodes(room.name,
              image: room.imagePath))
            'Meja 01–20',
        ].join('  /  '),
        description: room.description,
        action: FilledButton.icon(
            onPressed: onBook,
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: const Text('Pesan ruangan')));
  }
}
