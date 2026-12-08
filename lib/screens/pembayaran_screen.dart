import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/reservasi_data.dart';
import '../models/reservation_policy.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../utils/ui.dart';
import '../widgets/primary_button.dart';

class PembayaranScreen extends StatefulWidget {
  const PembayaranScreen({super.key, required this.reservasi});

  final ReservasiData reservasi;

  @override
  State<PembayaranScreen> createState() => _PembayaranScreenState();
}

class _PembayaranScreenState extends State<PembayaranScreen> {
  final _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
  final _picker = ImagePicker();
  PaymentPlan _plan = PaymentPlan.full;
  Uint8List? _photo;
  bool _picking = false;
  bool _uploading = false;

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (dialog) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.pop(dialog, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih foto dari galeri'),
              onTap: () => Navigator.pop(dialog, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    setState(() => _picking = true);
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 75,
      );
      if (picked == null || !mounted) return;
      if (await picked.length() > ApiService.maxProofBytes) {
        if (mounted) showMessage(context, 'Ukuran foto maksimal 700 KB.');
        return;
      }
      final bytes = await picked.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 32);
      codec.dispose();
      if (mounted) setState(() => _photo = bytes);
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Foto tidak bisa dibuka. Pilih JPG atau PNG.');
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit() async {
    if (_uploading || _picking) return;

    final reservation = widget.reservasi;
    final id = reservation.id;
    final photo = _photo;
    if (id == null || photo == null) {
      showMessage(context, 'Pilih foto bukti pembayaran terlebih dahulu.');
      return;
    }
    final deadline = reservation.batasBayar;
    if (deadline != null && !deadline.isAfter(DateTime.now())) {
      showMessage(context, 'Batas waktu pembayaran sudah lewat.');
      return;
    }

    setState(() => _uploading = true);
    final result = await ApiService.uploadBuktiBayar(
      reservationId: id,
      payment: _plan,
      photo: photo,
    );
    if (!mounted) return;
    setState(() => _uploading = false);
    if (!result.success) {
      showMessage(context, result.message);
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final reservation = widget.reservasi;
    final total = reservation.totalHarga;
    final amountDue = _plan.amountFor(total);
    final busy = _uploading || _picking;
    final photo = _photo;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(title: const Text('Pembayaran')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(reservation.namaRuanganLengkap,
                    style: Theme.of(context).textTheme.headlineSmall),
                Text(
                    '${reservation.tanggalKedatangan} · ${reservation.waktu} WIB'),
                Text(reservation.jumlahOrang),
                if (reservation.kodeMeja case final code?) Text('Meja $code'),
                const Divider(height: 32),
                Text('Total reservasi: ${_currency.format(total)}'),
                const SizedBox(height: 16),
                if (total == 0) ...[
                  const Text('Reservasi ini tidak memerlukan pembayaran.'),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: 'Selesai',
                    onPressed: () => Navigator.pop(context, true),
                  ),
                ] else ...[
                  Text('Pilihan pembayaran',
                      style: Theme.of(context).textTheme.titleMedium),
                  Wrap(
                    spacing: 10,
                    children: [
                      for (final plan in PaymentPlan.values)
                        ChoiceChip(
                          label: Text(plan.label),
                          selected: _plan == plan,
                          onSelected:
                              busy ? null : (_) => setState(() => _plan = plan),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Bayar sekarang: ${_currency.format(amountDue)}',
                      style: Theme.of(context).textTheme.titleMedium),
                  if (_plan == PaymentPlan.deposit)
                    Text(
                        'Sisa pembayaran: ${_currency.format(total - amountDue)}'),
                  const Divider(height: 32),
                  Text('Bayar dengan QRIS',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Center(
                    child: Image.asset(
                      'assets/images/qris.png',
                      width: 240,
                      fit: BoxFit.contain,
                      semanticLabel: 'QRIS Tabebuya',
                      errorBuilder: (_, __, ___) => const Column(
                        children: [
                          Icon(Icons.qr_code_2_rounded, size: 112),
                          Text('QRIS DEMO'),
                          Text(
                              'Simulasi. Jangan transfer atau unggah bukti asli.',
                              textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 32),
                  Text('Bukti pembayaran',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (photo != null)
                    Image.memory(photo, height: 180, fit: BoxFit.contain),
                  OutlinedButton.icon(
                    onPressed: busy ? null : _pickPhoto,
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label:
                        Text(photo == null ? 'Pilih foto bukti' : 'Ganti foto'),
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: _uploading ? 'Mengirim…' : 'Kirim bukti pembayaran',
                    onPressed: busy || photo == null ? null : _submit,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
