import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/reservasi_data.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../utils/ui.dart';
import '../widgets/primary_button.dart';

/// Layar pembayaran: tampil QRIS, hitung mundur batas bayar, upload bukti bayar.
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

  Timer? _timer;
  Duration? _sisa;
  XFile? _bukti;
  bool _uploading = false;

  ReservasiData get _r => widget.reservasi;
  bool get _kedaluwarsa => _sisa != null && _sisa! <= Duration.zero;

  @override
  void initState() {
    super.initState();
    _hitungSisa();
    if (_r.batasBayar != null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _hitungSisa());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _hitungSisa() {
    final batas = _r.batasBayar;
    if (batas == null) return;
    final sisa = batas.difference(DateTime.now());
    if (!mounted) return;
    setState(() => _sisa = sisa.isNegative ? Duration.zero : sisa);
    if (sisa.isNegative) _timer?.cancel();
  }

  String _fmtSisa(Duration d) {
    String dua(int n) => n.toString().padLeft(2, '0');
    return '${dua(d.inHours)}:${dua(d.inMinutes % 60)}:${dua(d.inSeconds % 60)}';
  }

  Future<void> _pilihGambar(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (picked != null && mounted) setState(() => _bukti = picked);
    } catch (_) {
      if (mounted) showMessage(context, 'Tidak dapat mengakses kamera/galeri');
    }
  }

  void _dialogSumber() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil foto'),
              onTap: () {
                Navigator.pop(ctx);
                _pilihGambar(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () {
                Navigator.pop(ctx);
                _pilihGambar(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _kirim() async {
    if (_uploading) return;
    if (_kedaluwarsa) {
      showMessage(context, 'Batas waktu pembayaran sudah habis');
      return;
    }
    if (_bukti == null) {
      showMessage(context, 'Pilih bukti pembayaran terlebih dahulu');
      return;
    }
    final id = int.tryParse(_r.id ?? '');
    if (id == null) {
      showMessage(context, 'ID reservasi tidak ditemukan');
      return;
    }
    setState(() => _uploading = true);
    final res = await ApiService.uploadBuktiBayar(
      reservationId: id,
      file: _bukti!,
    );
    if (!mounted) return;
    setState(() => _uploading = false);

    if (!res.success) {
      showMessage(context, res.message);
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Bukti terkirim'),
        content: const Text(
          'Pembayaran kamu sedang diverifikasi admin. '
          'Status reservasi bisa dilihat di Riwayat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(title: const Text('Pembayaran')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ===== Hitung mundur =====
                if (_sisa != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (_kedaluwarsa ? Colors.red : AppColors.pending)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _kedaluwarsa ? Icons.timer_off : Icons.timer_outlined,
                          color: _kedaluwarsa ? Colors.red : AppColors.pending,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _kedaluwarsa
                                ? 'Waktu pembayaran habis. Reservasi dibatalkan otomatis.'
                                : 'Selesaikan pembayaran dalam ${_fmtSisa(_sisa!)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),

                // ===== Ringkasan =====
                const _Judul('Ringkasan Reservasi'),
                _Baris('Nama', _r.namaLengkap),
                _Baris('Tanggal', _r.tanggalKedatangan),
                _Baris('Waktu', _r.waktu),
                _Baris('Tempat', _r.ruangan),
                _Baris('Jumlah orang', _r.jumlahOrang),
                const Divider(height: 24, color: AppColors.divider),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Bayar',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    Text(
                      _currency.format(_r.totalHarga),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: AppColors.button,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // ===== QRIS =====
                const _Judul('Scan QRIS'),
                Center(
                  child: Container(
                    width: 220,
                    height: 220,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.divider),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Image.asset(
                      'assets/images/qris_dummy.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Icon(Icons.qr_code_2,
                            size: 120, color: Colors.grey),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Center(
                  child: Text(
                    'QRIS contoh (dummy) untuk keperluan demo',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(height: 20),

                // ===== Upload bukti =====
                const _Judul('Bukti Pembayaran'),
                InkWell(
                  onTap: _kedaluwarsa ? null : _dialogSumber,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: double.infinity,
                    height: 180,
                    decoration: BoxDecoration(
                      color: AppColors.fieldBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.divider),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _bukti == null
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.upload_file,
                                  size: 40, color: AppColors.button),
                              SizedBox(height: 8),
                              Text('Ketuk untuk unggah bukti bayar'),
                            ],
                          )
                        : FutureBuilder<Uint8List>(
                            future: _bukti!.readAsBytes(),
                            builder: (ctx, snap) {
                              if (!snap.hasData) {
                                return const Center(
                                    child: CircularProgressIndicator());
                              }
                              return Image.memory(snap.data!,
                                  fit: BoxFit.cover);
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 20),

                Center(
                  child: PrimaryButton(
                    label: _uploading ? 'Mengirim...' : 'Kirim Bukti Bayar',
                    width: 200,
                    height: 45,
                    onPressed: (_uploading || _kedaluwarsa) ? null : _kirim,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
      );
}

class _Baris extends StatelessWidget {
  const _Baris(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 110,
              child: Text(label,
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 13)),
            ),
            Expanded(
              child: Text(value,
                  style:
                      const TextStyle(color: AppColors.textDark, fontSize: 13)),
            ),
          ],
        ),
      );
}
