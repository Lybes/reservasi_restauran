import 'package:flutter/material.dart';

import '../models/reservasi_data.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';

/// Bagian kartu reservasi (layar admin): tampilkan bukti bayar + tombol Terima/Tolak.
/// Simpan di lib/widgets/bukti_bayar_section.dart
class BuktiBayarSection extends StatelessWidget {
  const BuktiBayarSection({
    super.key,
    required this.r,
    required this.onTerima,
    required this.onTolak,
  });

  final ReservasiData r;
  final VoidCallback onTerima;
  final VoidCallback onTolak;

  bool get _bisaDiverifikasi => r.status == 'Menunggu Verifikasi';

  void _perbesar(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: InteractiveViewer(
          child: Image.network(url, fit: BoxFit.contain),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bukti = r.buktiBayar;

    if (bukti == null || bukti.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          r.status == 'Menunggu Pembayaran'
              ? 'Belum ada bukti pembayaran.'
              : 'Tidak ada bukti pembayaran.',
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
      );
    }

    final url = ApiService.buktiUrl(bukti);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        const Text(
          'Bukti Pembayaran',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => _perbesar(context, url),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              url,
              height: 160,
              width: double.infinity,
              fit: BoxFit.cover,
              loadingBuilder: (_, child, progress) => progress == null
                  ? child
                  : const SizedBox(
                      height: 160,
                      child: Center(child: CircularProgressIndicator()),
                    ),
              errorBuilder: (_, __, ___) => Container(
                height: 160,
                color: AppColors.fieldBg,
                alignment: Alignment.center,
                child: const Text('Gambar tidak dapat dimuat'),
              ),
            ),
          ),
        ),
        if (_bisaDiverifikasi) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onTolak,
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Tolak'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onTerima,
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Terima'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.button,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}