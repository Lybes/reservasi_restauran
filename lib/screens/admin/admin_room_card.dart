import 'package:flutter/material.dart';

import '../../models/reservation_policy.dart';
import '../../theme/app_colors.dart';
import '../../widgets/reservation_photo.dart';

class AdminRoomCard extends StatelessWidget {
  const AdminRoomCard({super.key, required this.room, required this.actions});

  final Map<String, dynamic> room;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final name = (room['nama_ruangan'] ?? 'Ruangan').toString();
    final image = room['gambar']?.toString();
    final description = room['deskripsi']?.toString() ?? '';
    final details = [
      if (room['kapasitas'] case final capacity?)
        'Kapasitas $capacity pelanggan',
      if (ReservationPolicy.isVvip(name, image: image))
        'Ruang 1 dan 2 · Minimum belanja Rp300.000'
      else if (ReservationPolicy.hasTableCodes(name, image: image))
        'Meja 01–20',
    ];

    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          spacing: 8,
          children: [
            SizedBox(
                width: double.infinity,
                height: 180,
                child: ReservationPhoto(image)),
            Text(name,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            if (details.isNotEmpty)
              Text(details.join(' · '),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textMuted)),
            if (description.isNotEmpty)
              Text(description, textAlign: TextAlign.center),
            Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: actions),
          ],
        ),
      ),
    );
  }
}
