import '../../widgets/restaurant_layout.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/reservasi_data.dart';
import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/ui.dart';
import '../../widgets/bukti_bayar_section.dart';
import 'admin_list_page.dart';

/// Padanan RiwayatScreen pelanggan yang disesuaikan untuk Admin.
/// Menggunakan model UI, kartu, font, dan pewarnaan yang sama dengan Riwayat pelanggan.
class AdminReservasiScreen extends StatefulWidget {
  const AdminReservasiScreen({super.key});

  @override
  State<AdminReservasiScreen> createState() => _AdminReservasiScreenState();
}

class _AdminReservasiScreenState extends State<AdminReservasiScreen> {
  final List<String> _filters = [
    'Semua',
    'Menunggu Pembayaran',
    'Menunggu Verifikasi',
    'Menunggu Konfirmasi',
    'Berhasil',
    'Selesai',
    'Dibatalkan',
  ];
  String _selectedFilter = 'Semua';
  String _searchQuery = '';

  final _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
  final _updating = <String>{};
  DateTime? _date;
  TimeOfDay? _arrival;

  Future<void> _pickDate() async {
    final date = await showDatePicker(
        context: context,
        initialDate: _date ?? DateTime.now(),
        firstDate: DateTime(1900),
        lastDate: DateTime(2100, 12, 31));
    if (mounted && date != null) setState(() => _date = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
        context: context, initialTime: _arrival ?? TimeOfDay.now());
    if (mounted && time != null) setState(() => _arrival = time);
  }

  bool _loading = true;
  bool _loadFailed = false;
  List<ReservasiData> _reservations = [];

  @override
  void initState() {
    super.initState();
    _loadReservations();
  }

  Future<void> _loadReservations() async {
    setState(() => _loading = true);
    try {
      final raw = await ApiService.fetchReservations(reportError: true);
      if (!mounted) return;
      setState(() {
        _reservations = raw.map(ReservasiData.fromJson).toList();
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

  Future<void> _updateStatus(ReservasiData item, String newStatus) async {
    final id = item.id;
    if (id == null || _updating.contains(id)) return;
    setState(() => _updating.add(id));
    final ok = await ApiService.updateReservationStatus(
      id,
      newStatus,
      expectedStatus: item.status,
    );
    if (!mounted) return;
    setState(() => _updating.remove(id));
    showMessage(
        context,
        ok
            ? 'Status diubah menjadi $newStatus.'
            : 'Status gagal diperbarui atau sudah berubah.');
    await _loadReservations();
  }

  Future<void> _deleteReservation(ReservasiData item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Hapus Reservasi'),
        content: Text(
            'Yakin ingin menghapus reservasi atas nama "${item.namaLengkap}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.cancel),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    final id = item.id;
    if (!mounted || confirmed != true || id == null || _updating.contains(id)) {
      return;
    }

    setState(() => _updating.add(id));
    final ok = await ApiService.deleteReservation(id);
    if (!mounted) return;
    setState(() => _updating.remove(id));
    showMessage(context,
        ok ? 'Reservasi berhasil dihapus.' : 'Gagal menghapus reservasi.');
    if (ok) await _loadReservations();
  }

  List<ReservasiData> get _filteredReservations {
    return _reservations.where((r) {
      if (_selectedFilter != 'Semua' && r.status != _selectedFilter) {
        return false;
      }
      if (_date != null &&
          r.tanggalKedatangan != _date!.toIso8601String().split('T').first) {
        return false;
      }
      if (_arrival != null) {
        final hour = _arrival!.hour.toString().padLeft(2, '0');
        final minute = _arrival!.minute.toString().padLeft(2, '0');
        final clock = '$hour:$minute';
        if (r.waktu.split(' - ').first != clock) return false;
      }
      final query = _searchQuery.toLowerCase();
      final matchName = r.namaLengkap.toLowerCase().contains(query);
      final matchRoom = r.namaRuanganLengkap.toLowerCase().contains(query);
      final matchNote = (r.catatan ?? '').toLowerCase().contains(query);
      final matchMenu = r.listMenu.toLowerCase().contains(query);
      final matchTable = r.kodeMeja?.contains(query) ?? false;
      return matchName || matchRoom || matchNote || matchMenu || matchTable;
    }).toList();
  } // pencarian secara lokal

  Color _statusColor(String status) {
    if (status.contains('Berhasil') || status.contains('dikonfirmasi')) {
      return AppColors.success;
    } else if (status.contains('Batal')) {
      return AppColors.cancel;
    } else if (status.contains('Selesai')) {
      return AppColors.button;
    }
    return AppColors.pending;
  }

  List<Widget> _buildActionButtons(ReservasiData data) {
    if (_updating.contains(data.id)) return [];
    switch (data.status) {
      case 'Menunggu Verifikasi':
        return [
          _actionButton(
            label: 'Terima bukti',
            color: AppColors.success,
            onPressed: () => _updateStatus(data, 'Berhasil'),
          ),
          _actionButton(
            label: 'Tolak bukti',
            outlined: true,
            color: AppColors.cancel,
            onPressed: () => _updateStatus(data, 'Menunggu Pembayaran'),
          ),
        ];
      case 'Menunggu Pembayaran':
        return [
          _actionButton(
            label: 'Batalkan reservasi',
            outlined: true,
            color: AppColors.cancel,
            onPressed: () => _updateStatus(data, 'Dibatalkan'),
          ),
        ];
      case 'Berhasil': // tombol: Tolak, selesai
        return [
          _actionButton(
            label: 'Tolak',
            outlined: true,
            color: AppColors.cancel,
            onPressed: () => _updateStatus(data, 'Dibatalkan'),
          ),
          _actionButton(
            label: 'Selesai',
            color: AppColors.button,
            onPressed: () => _updateStatus(data, 'Selesai'),
          ),
        ];

      case 'Menunggu Konfirmasi':
        return [
          _actionButton(
            label: 'Terima',
            color: AppColors.success,
            onPressed: () => _updateStatus(data, 'Berhasil'),
          ),
          _actionButton(
            label: 'Tolak',
            outlined: true,
            color: AppColors.cancel,
            onPressed: () => _updateStatus(data, 'Dibatalkan'),
          ),
        ];
      default:
        return [];
    }
  }

  Widget _actionButton({
    required String label,
    required Color color,
    required VoidCallback onPressed,
    bool outlined = false,
  }) {
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(6));
    const padding = EdgeInsets.symmetric(vertical: 8);

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 6),
        child: outlined
            ? OutlinedButton(
                onPressed: onPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: color,
                  side: BorderSide(color: color),
                  padding: padding,
                  shape: shape,
                ),
                child: Text(label, style: const TextStyle(fontSize: 12)),
              )
            : FilledButton(
                onPressed: onPressed,
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  padding: padding,
                  shape: shape,
                ),
                child: Text(label, style: const TextStyle(fontSize: 12)),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filteredReservations;
    return AdminListPage(
      title: 'Kelola Reservasi',
      action: IconButton(
        onPressed: _loadReservations,
        icon: const Icon(Icons.refresh),
        tooltip: 'Segarkan',
      ),
      onRefresh: _loadReservations,
      loading: _loading,
      loadFailed: _loadFailed,
      itemCount: rows.length,
      itemBuilder: (_, index) => _buildRiwayatCardModel(rows[index]),
      emptyMessage: 'Tidak ada reservasi yang sesuai.',
      controls: [
        CatalogSearch(
            hint: 'Cari pelanggan, ruangan, atau menu',
            onChanged: (value) => setState(() => _searchQuery = value)),
        Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.divider)),
            child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.tonalIcon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today),
                      label: Text(_date == null
                          ? 'Semua tanggal'
                          : (DateUtils.isSameDay(_date, DateTime.now())
                                  ? 'Hari ini · '
                                  : '') +
                              MaterialLocalizations.of(context)
                                  .formatMediumDate(_date!))),
                  OutlinedButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.access_time),
                      label: Text(_arrival == null
                          ? 'Semua waktu'
                          : _arrival!.format(context))),
                  if (_date != null || _arrival != null)
                    TextButton(
                        onPressed: () => setState(() {
                              _date = null;
                              _arrival = null;
                            }),
                        child: const Text('Semua jadwal')),
                ])),
        CatalogFilters(
            options: _filters,
            selected: _selectedFilter,
            onSelect: (value) => setState(() => _selectedFilter = value)),
      ],
    );
  }

  Widget _buildRiwayatCardModel(ReservasiData data) {
    final statusColor = _statusColor(data.status);

    return Card(
      elevation: 1,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.divider)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nama Ruangan (sama persis dengan _RiwayatCard)
            Text(
              data.namaRuanganLengkap,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            // Nama Pelanggan
            _InfoRow(
              icon: Icons.person,
              text: data.namaLengkap,
            ),
            const SizedBox(height: 4),

            // Tanggal & Waktu Kedatangan
            _InfoRow(
              icon: Icons.calendar_today,
              text: '${data.tanggalKedatangan} • ${data.waktu}',
            ),
            const SizedBox(height: 4),

            // Jumlah Orang
            _InfoRow(icon: Icons.groups, text: data.jumlahOrang),
            if (data.kodeMeja case final code?)
              _InfoRow(icon: Icons.table_restaurant, text: 'Meja $code'),
            if (data.jenisPembayaran case final payment?)
              _InfoRow(
                icon: Icons.qr_code,
                text:
                    'QRIS · $payment · ${_currency.format(data.jumlahDibayar ?? 0)}',
              ),
            if (data.fotoBuktiBayar != null ||
                (data.buktiBayar?.isNotEmpty ?? false) ||
                data.status == 'Menunggu Verifikasi')
              BuktiBayarSection(reservasi: data),
            const SizedBox(height: 4),

            // List Menu
            _InfoRow(icon: Icons.restaurant_menu, text: data.listMenu),
            if (data.catatan != null && data.catatan!.isNotEmpty) ...[
              const SizedBox(height: 4),
              _InfoRow(icon: Icons.notes, text: data.catatan!),
            ],
            const SizedBox(height: 6),

            Row(
              children: [
                const Text('Status ',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                Flexible(
                  child: Text(data.status,
                      style: TextStyle(
                          color: statusColor, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.divider),
            const SizedBox(height: 8),

            // Tombol Aksi Admin
            Row(
              children: [
                ..._buildActionButtons(data),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: AppColors.cancel, size: 20),
                  onPressed: data.id == null || _updating.contains(data.id)
                      ? null
                      : () => _deleteReservation(data),
                  tooltip: 'Hapus reservasi',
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
