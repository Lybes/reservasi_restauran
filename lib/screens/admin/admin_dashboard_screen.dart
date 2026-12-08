import '../../widgets/reservation_photo.dart';
import '../../widgets/restaurant_layout.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/reservasi_data.dart';

import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/ui.dart';
import '../../widgets/catalog_list.dart';
import 'admin_room_card.dart';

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
  bool _loadFailed = false;
  final _updating = <String>{};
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
    try {
      final name = await ApiService.currentUserNama();
      final pending = await ApiService.fetchReservations(reportError: true);
      final stats = ApiService.adminStats(pending);
      if (!mounted) return;
      setState(() {
        if (name != null && name.isNotEmpty) _adminName = name;
        _stats = stats;
        _recentPending = pending
            .where((reservation) =>
                reservation['status'] == 'Menunggu Konfirmasi' ||
                reservation['status'] == 'Menunggu Verifikasi')
            .take(3)
            .toList();
        _loadFailed = false;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadFailed = true;
        _loading = false;
      });
    }
  }

  Future<void> _updateStatus(String id, String status) async {
    if (_updating.contains(id)) return;
    setState(() => _updating.add(id));
    final success = await ApiService.updateReservationStatus(
      id,
      status,
      expectedStatus: 'Menunggu Konfirmasi',
    );
    if (!mounted) return;
    setState(() => _updating.remove(id));
    showMessage(
        context,
        success
            ? 'Status reservasi diubah menjadi $status.'
            : 'Status gagal diperbarui atau sudah berubah.');
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_loadFailed) {
      return Center(
        child: TextButton.icon(
          onPressed: _loadData,
          icon: const Icon(Icons.refresh),
          label: const Text('Gagal memuat dasbor. Coba lagi'),
        ),
      );
    }
    final totalRev =
        num.tryParse(_stats['total_revenue']?.toString() ?? '0') ?? 0;

    return RestaurantPage(onRefresh: _loadData, children: [
      Text(
        'Hai, $_adminName (Admin)',
        style: Theme.of(context)
            .textTheme
            .titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 12),
      const SizedBox(
        width: double.infinity,
        height: 190,
        child: ReservationPhoto('restaurant.png'),
      ),
      const SizedBox(height: 16),
      const Text('Panel Pengelolaan Reservasi Restoran',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 6, children: [
        OutlinedButton.icon(
          onPressed: widget.onGoToMenu,
          icon: const Icon(Icons.restaurant_menu),
          label: const Text('Kelola Menu'),
        ),
        OutlinedButton.icon(
          onPressed: widget.onGoToRuangan,
          icon: const Icon(Icons.table_restaurant_outlined),
          label: const Text('Kelola Ruangan'),
        ),
      ]),
      const SizedBox(height: 16),
      const Text('Ringkasan Aktivitas',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      LayoutBuilder(builder: (_, bounds) {
        final width = (bounds.maxWidth - 12) / 2;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final metric in [
            _StatCard(
                title: 'Total Reservasi',
                count: "${_stats['total_reservations'] ?? '-'}",
                icon: Icons.event_note_outlined,
                color: AppColors.primary),
            _StatCard(
                title: 'Perlu Konfirmasi',
                count: "${_stats['pending_reservations'] ?? '-'}",
                icon: Icons.schedule,
                color: AppColors.pending),
            _StatCard(
                title: 'Dikonfirmasi',
                count: "${_stats['confirmed_reservations'] ?? '-'}",
                icon: Icons.check_circle_outline,
                color: AppColors.success),
            _StatCard(
                title: 'Pembayaran tercatat',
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
        const Expanded(
          child: Text('Perlu Ditindaklanjuti',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        TextButton(
            onPressed: widget.onGoToReservasi,
            child: const Text('Lihat Semua')),
      ]),
      const SizedBox(height: 8),
      if (_recentPending.isEmpty)
        const RestaurantEmpty('Belum ada reservasi yang menunggu konfirmasi.',
            Icons.event_available_outlined)
      else
        for (final reservation in _recentPending)
          _AdminPendingCard(
            data: reservation,
            onView: widget.onGoToReservasi,
            updating: _updating.contains(reservation['id'].toString()),
            onApprove: () =>
                _updateStatus(reservation['id'].toString(), 'Berhasil'),
            onReject: () =>
                _updateStatus(reservation['id'].toString(), 'Dibatalkan'),
          ),
      const SizedBox(height: 20),
      const Text('Ruangan & Meja Restoran',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      CatalogList(
        load: () => ApiService.fetchRooms(reportError: true),
        empty: 'Belum ada data ruangan.',
        builder: (rooms) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            for (final room in rooms)
              AdminRoomCard(
                room: room,
                actions: [
                  FilledButton(
                      onPressed: widget.onGoToRuangan,
                      child: const Text('Kelola Ruangan')),
                ],
              ),
          ],
        ),
      ),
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
    required this.onView,
    required this.updating,
  });

  final Map<String, dynamic> data;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final VoidCallback onView;
  final bool updating;

  @override
  Widget build(BuildContext context) {
    final reservation = ReservasiData.fromJson(data);
    final status = reservation.status;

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
            Text(
              reservation.namaRuanganLengkap,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _InfoRow(icon: Icons.person, text: reservation.namaLengkap),
            const SizedBox(height: 4),
            _InfoRow(
                icon: Icons.calendar_today,
                text:
                    '${reservation.tanggalKedatangan} · ${reservation.waktu}'),
            const SizedBox(height: 4),
            _InfoRow(icon: Icons.groups, text: reservation.jumlahOrang),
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
            if (status == 'Menunggu Verifikasi')
              OutlinedButton(
                  onPressed: onView, child: const Text('Periksa bukti'))
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: updating ? null : onReject,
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
                      onPressed: updating ? null : onApprove,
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
