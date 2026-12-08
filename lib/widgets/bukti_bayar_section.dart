import 'package:flutter/material.dart';

import '../models/reservasi_data.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';

class BuktiBayarSection extends StatelessWidget {
  const BuktiBayarSection({super.key, required this.reservasi});

  final ReservasiData reservasi;

  @override
  Widget build(BuildContext context) {
    final photo = reservasi.fotoBuktiBayar;
    final legacyUrl = reservasi.buktiBayar;
    final ImageProvider? picture = photo != null
        ? MemoryImage(photo)
        : legacyUrl != null && legacyUrl.isNotEmpty
            ? NetworkImage(ApiService.buktiUrl(legacyUrl))
            : null;
    if (picture == null) {
      return const Text('Belum ada foto bukti pembayaran.');
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.receipt_long, color: AppColors.primary),
      title: const Text('Lihat foto bukti pembayaran'),
      trailing: const Icon(Icons.open_in_full, size: 18),
      onTap: () => showDialog<void>(
        context: context,
        builder: (dialog) => Dialog(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: InteractiveViewer(
              child: Image(
                image: picture,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('Foto bukti pembayaran tidak dapat dimuat.'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
