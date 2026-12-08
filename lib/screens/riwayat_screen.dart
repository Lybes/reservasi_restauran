import '../widgets/reservation_photo.dart';
import '../widgets/restaurant_layout.dart';
import 'package:flutter/material.dart';

import '../models/reservasi_data.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import 'pembayaran_screen.dart';

/// Padanan RiwayatFragment + RiwayatAdapter + item_riwayat.xml.
class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  bool _loading = true;
  List<ReservasiData> _dbRiwayat = [];

  @override
  void initState() {
    super.initState();
    _fetchDbRiwayat();
  }

  Future<void> _fetchDbRiwayat() async {
    setState(() => _loading = true);

    try {
      final raw = await ApiService.fetchReservations(reportError: true);

      debugPrint('JUMLAH RIWAYAT: ${raw.length}');

      final parsed = raw.map((j) => ReservasiData.fromJson(j)).toList();

      if (!mounted) return;

      setState(() {
        _dbRiwayat = parsed;
        _loading = false;
      });
    } catch (e) {
      debugPrint('RIWAYAT ERROR: $e');

      if (!mounted) return;

      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return RestaurantPage(onRefresh: _fetchDbRiwayat, children: [
      RestaurantBanner(
          title: 'Riwayat reservasi',
          photo: 'outdoor.png',
          action: OutlinedButton.icon(
              onPressed: _fetchDbRiwayat,
              style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white70)),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Segarkan'))),
      const SizedBox(height: 18),
      if (_loading)
        const Center(child: CircularProgressIndicator())
      else if (_dbRiwayat.isEmpty)
        const RestaurantEmpty('Reservasi Anda akan muncul di sini.',
            Icons.calendar_today_outlined)
      else
        CatalogWrap(minWidth: 360, children: [
          for (final data in _dbRiwayat)
            _RiwayatCard(
              data: data,
              onPay: data.status == 'Menunggu Pembayaran' && data.totalHarga > 0
                  ? () async {
                      final submitted = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                            builder: (_) => PembayaranScreen(reservasi: data)),
                      );
                      if (mounted && submitted == true) await _fetchDbRiwayat();
                    }
                  : null,
            ),
        ]),
    ]);
  }
}

class _RiwayatCard extends StatelessWidget {
  const _RiwayatCard({required this.data, this.onPay});

  final ReservasiData data;
  final VoidCallback? onPay;

  Color get _statusColor {
    if (data.status.contains('Berhasil') ||
        data.status.contains('dikonfirmasi')) {
      return AppColors.success;
    } else if (data.status.contains('Batal')) {
      return AppColors.cancel;
    } else if (data.status.contains('Selesai')) {
      return AppColors.primary;
    }
    return AppColors.pending;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.divider, width: 0.8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReservationPhoto(data.roomImage),
            if (data.kodeMeja case final code?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Meja $code'),
              ),
            if (onPay != null)
              TextButton(
                  onPressed: onPay, child: const Text('Lanjut pembayaran')),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                    child: Text(
                  data.namaRuanganLengkap,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                )),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    data.status,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.calendar_today,
              text: '${data.tanggalKedatangan} • ${data.waktu}',
            ),
            const SizedBox(height: 4),
            _InfoRow(icon: Icons.groups, text: data.jumlahOrang),
            const SizedBox(height: 4),
            _InfoRow(icon: Icons.restaurant_menu, text: data.listMenu),
            if (data.catatan != null && data.catatan!.isNotEmpty) ...[
              const SizedBox(height: 4),
              _InfoRow(icon: Icons.notes, text: data.catatan!),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13, color: AppColors.textDark),
          ),
        ),
      ],
    );
  }
}
