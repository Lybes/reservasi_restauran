import '../../widgets/reservation_photo.dart';
import '../../widgets/restaurant_layout.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/ui.dart';

/// Padanan BerandaScreen pelanggan yang disesuaikan untuk Admin.
/// Menggunakan model UI, tata letak, dan komponen yang sama persis dengan Beranda pelanggan.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.onGoToReservasi,
    required this.onGoToMenu,
    required this.onGoToRuangan,
  });

  final VoidCallback onGoToReservasi;
  final VoidCallback onGoToMenu;
  final VoidCallback onGoToRuangan;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

  bool _loading = true;
  String _adminName = 'Admin';
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _recentPending = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final name = await ApiService.currentUserNama();
    final stats = await ApiService.fetchAdminStats();
    final pendingRes =
        await ApiService.fetchReservations(status: 'Menunggu Konfirmasi');

    if (!mounted) return;
    setState(() {
      if (name != null && name.isNotEmpty) _adminName = name;
      if (stats != null) _stats = stats;
      _recentPending = pendingRes.take(3).toList();
      _loading = false;
    });
  }

  Future<void> _updateStatus(String id, String status) async {
    final success = await ApiService.updateReservationStatus(id, status);
    if (!mounted) return;
    if (success) {
      showMessage(context, 'Status reservasi berhasil diubah: $status');
      _loadData();
    } else {
      showMessage(context, 'Gagal memperbarui status');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    final totalRev =
        num.tryParse(_stats['total_revenue']?.toString() ?? '0') ?? 0;

    return RestaurantPage(onRefresh: _loadData, children: [
      RestaurantBanner(
          title: 'Beranda restoran',
          caption: 'Selamat datang, $_adminName',
          photo: 'indoor.png'),
      const SizedBox(height: 24),
      const Text('Ringkasan reservasi', style: editorialTitle),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (_, bounds) {
        final width = (bounds.maxWidth - (bounds.maxWidth >= 750 ? 36 : 12)) /
            (bounds.maxWidth >= 750 ? 4 : 2);
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final metric in [
            _StatCard(
                title: 'Total reservasi',
                count: "${_stats['total_reservations'] ?? '-'}",
                icon: Icons.event_note_outlined,
                color: AppColors.primary),
            _StatCard(
                title: 'Menunggu',
                count: "${_stats['pending_reservations'] ?? '-'}",
                icon: Icons.schedule,
                color: AppColors.pending),
            _StatCard(
                title: 'Dikonfirmasi',
                count: "${_stats['confirmed_reservations'] ?? '-'}",
                icon: Icons.check_circle_outline,
                color: AppColors.success),
            _StatCard(
                title: 'Estimasi masuk',
                count: _stats.containsKey('total_revenue')
                    ? _currency.format(totalRev)
                    : '-',
                icon: Icons.payments_outlined,
                color: AppColors.primary,
                isSmallText: true),
          ])
            SizedBox(width: width, child: metric),
        ]);
      }),
      const SizedBox(height: 24),
      Row(children: [
        Expanded(
            child: Text('Perlu konfirmasi',
                style: editorialTitle.copyWith(fontSize: 25))),
        TextButton(
            onPressed: widget.onGoToReservasi, child: const Text('Lihat semua'))
      ]),
      const SizedBox(height: 10),
      if (_recentPending.isEmpty)
        const RestaurantEmpty('Belum ada reservasi yang menunggu konfirmasi.',
            Icons.event_available_outlined)
      else
        CatalogWrap(minWidth: 360, children: [
          for (final resv in _recentPending)
            _AdminPendingCard(
                data: resv,
                onApprove: () =>
                    _updateStatus(resv['id'].toString(), 'Berhasil'),
                onReject: () =>
                    _updateStatus(resv['id'].toString(), 'Dibatalkan'))
        ]),
      const SizedBox(height: 20),
      Wrap(spacing: 12, runSpacing: 8, children: [
        OutlinedButton.icon(
            onPressed: widget.onGoToMenu,
            icon: const Icon(Icons.restaurant_menu),
            label: const Text('Kelola menu')),
        OutlinedButton.icon(
            onPressed: widget.onGoToRuangan,
            icon: const Icon(Icons.table_restaurant_outlined),
            label: const Text('Kelola ruangan')),
      ]),
    ]);
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    this.isSmallText = false,
  });

  final String title;
  final String count;
  final IconData icon;
  final Color color;
  final bool isSmallText;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.divider)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                    child: Text(
                  title,
                  style:
                      const TextStyle(fontSize: 13, color: AppColors.textMuted),
                )),
                Icon(icon, color: color, size: 20),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              count,
              style: TextStyle(
                fontSize: isSmallText ? 16 : 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Menggunakan model _RiwayatCard yang sama dengan pelanggan
class _AdminPendingCard extends StatelessWidget {
  const _AdminPendingCard({
    required this.data,
    required this.onApprove,
    required this.onReject,
  });

  final Map<String, dynamic> data;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final room = (data['nama_ruangan'] ?? 'Ruangan tidak tersedia').toString();
    final name =
        (data['customer_name'] ?? data['user_nama'] ?? 'Pelanggan').toString();
    String tanggal = (data['tanggal'] ?? '').toString();
    if (tanggal.contains('T')) tanggal = tanggal.split('T')[0];
    final jamMulai =
        data['jam_mulai']?.toString().split(':').take(2).join(':') ?? '-';
    final orang = '${data['jumlah_orang'] ?? '-'} pelanggan';
    final status = (data['status'] ?? 'Menunggu Konfirmasi').toString();

    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.divider)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ReservationPhoto(data['room_gambar']?.toString()),
            const SizedBox(height: 12),
            Text(
              room,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _InfoRow(icon: Icons.person, text: name),
            const SizedBox(height: 4),
            _InfoRow(icon: Icons.calendar_today, text: '$tanggal • $jamMulai'),
            const SizedBox(height: 4),
            _InfoRow(icon: Icons.groups, text: orang),
            const SizedBox(height: 4),
            Row(
              children: [
                const Text('Status: ',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                Flexible(
                    child: Text(status,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.pending))),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.cancel,
                      side: const BorderSide(color: AppColors.cancel),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                    ),
                    child: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: onApprove,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6)),
                    ),
                    child: const Text('Terima'),
                  ),
                ),
              ],
            ),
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
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }
}
