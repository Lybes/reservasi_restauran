import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/cart_store.dart';
import '../data/reservasi_store.dart';
import '../models/reservasi_data.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../utils/ui.dart';
import '../widgets/cart_crud_modal.dart';
import '../widgets/primary_button.dart';
import 'menu_list_screen.dart';
import 'pembayaran_screen.dart';

/// Padanan ReservasiFragment + fragment_reservasi.xml.
class ReservasiScreen extends StatefulWidget {
  const ReservasiScreen({super.key});

  @override
  State<ReservasiScreen> createState() => _ReservasiScreenState();
}

class _ReservasiScreenState extends State<ReservasiScreen> {
  // ===== Konfigurasi =====
  static const _jamBuka = 10; // 10:00
  static const _jamTutup = 19; // 19:00
  static const _minSpendVvip = 300000;

  static const _opsiJumlahOrang = [
    _OpsiOrang('1 orang', Icons.person),
    _OpsiOrang('2-4 orang', Icons.people),
    _OpsiOrang('5-10 orang', Icons.groups),
    _OpsiOrang('10+ orang', Icons.diversity_3),
  ];

  static const _opsiRuangan = [
    _OpsiRuangan(
      nama: 'VVIP',
      icon: Icons.workspace_premium,
      deskripsi: 'Privat & eksklusif',
    ),
    _OpsiRuangan(
      nama: 'Indoor',
      icon: Icons.ac_unit,
      deskripsi: 'Ber-AC & nyaman',
    ),
    _OpsiRuangan(
      nama: 'Outdoor',
      icon: Icons.park_outlined,
      deskripsi: 'Udara terbuka',
    ),
  ];

  // ===== Format =====
  final _dateFormat = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
  final _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

  // ===== Controller =====
  final _jadwalCtrl = TextEditingController(); // 1 field: tanggal + waktu
  final _namaCtrl = TextEditingController();
  final _menuCtrl = TextEditingController();

  // ===== State =====
  late DateTime _selectedDate;
  TimeOfDay? _jamMulai;
  TimeOfDay? _jamSelesai;
  String? _jumlahOrang;
  String? _ruangan;
  String? _kodeMeja; // '01'..'20' atau 'Ruang 1' / 'Ruang 2'
  bool _submitting = false;

  // Meja yang sudah terisi pada tanggal + jam + ruangan terpilih
  Set<String> _mejaTerisi = {};
  bool _loadingMeja = false;
  int _loadToken = 0;

  // ===== Lifecycle =====
  @override
  void initState() {
    super.initState();
    _resetForm(notify: false);
    _prefillName();
  }

  @override
  void dispose() {
    _jadwalCtrl.dispose();
    _namaCtrl.dispose();
    _menuCtrl.dispose();
    super.dispose();
  }

  // ===== Nama =====
  Future<void> _prefillName() async {
    final name = await ApiService.currentUserNama();
    if (name != null && name.isNotEmpty && mounted) {
      setState(() => _namaCtrl.text = name);
    }
  }

  // ===== Reset Form =====
  void _resetForm({bool notify = true}) {
    void apply() {
      _selectedDate = DateTime.now();
      _jadwalCtrl.clear();
      _jamMulai = null;
      _jamSelesai = null;
      _menuCtrl.clear();
      _jumlahOrang = null;
      _ruangan = null;
      _kodeMeja = null;
      _mejaTerisi = {};
      CartStore.instance.clear();
    }

    if (notify) {
      setState(apply);
    } else {
      apply();
    }
  }

  // ===== Helper Waktu =====
  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  int _menit(TimeOfDay t) => t.hour * 60 + t.minute;

  bool get _hariIni => DateUtils.isSameDay(_selectedDate, DateTime.now());

  String get _waktuText {
    if (_jamMulai == null || _jamSelesai == null) return '';
    return '${_fmt(_jamMulai!)} - ${_fmt(_jamSelesai!)}';
  }

  String get _jadwalText => (_jamMulai == null || _jamSelesai == null)
      ? ''
      : '${_dateFormat.format(_selectedDate)} • $_waktuText';

  // ===== Jadwal (tanggal -> jam mulai -> jam selesai) =====
  Future<TimeOfDay?> _ambilJam(String helpText, TimeOfDay initial) {
    return showTimePicker(
      context: context,
      initialTime: initial,
      helpText: helpText,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
  }

  /// Satu alur: tanggal -> jam mulai -> jam selesai. Batal di tengah = tidak ada yang berubah.
  Future<void> _pickJadwal() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      helpText: 'PILIH TANGGAL',
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final isToday = DateUtils.isSameDay(date, DateTime.now());

    final mulai = await _ambilJam(
      'JAM MULAI',
      _jamMulai ?? const TimeOfDay(hour: _jamBuka, minute: 0),
    );
    if (mulai == null || !mounted) return;
    final mMulai = _menit(mulai);
    if (mMulai < _jamBuka * 60 || mMulai > _jamTutup * 60) {
      showMessage(context, 'Jam operasional 10:00 - 19:00');
      return;
    }
    if (isToday && mMulai <= _menit(TimeOfDay.now())) {
      showMessage(context, 'Jam mulai sudah lewat, pilih jam yang akan datang');
      return;
    }

    final h = mulai.hour + 1;
    final selesai = await _ambilJam(
      'JAM SELESAI',
      h >= _jamTutup
          ? const TimeOfDay(hour: _jamTutup, minute: 0)
          : TimeOfDay(hour: h, minute: mulai.minute),
    );
    if (selesai == null || !mounted) return;
    final mSelesai = _menit(selesai);
    if (mSelesai <= mMulai) {
      showMessage(context, 'Jam selesai harus setelah jam mulai');
      return;
    }
    if (mSelesai > _jamTutup * 60) {
      showMessage(context, 'Jam operasional 10:00 - 19:00');
      return;
    }

    setState(() {
      _selectedDate = date;
      _jamMulai = mulai;
      _jamSelesai = selesai;
      _jadwalCtrl.text = _jadwalText;
      _kodeMeja = null;
    });
    _refreshMeja(); // memanggil pengecekan meja
  }

  // ===== Ketersediaan Meja =====
  /// Format ruangan yang disimpan: "Indoor - Meja 05" / "VVIP - Ruang 1".
  String _labelRuangan(String ruangan, String kode) =>
      ruangan == 'VVIP' ? 'VVIP - $kode' : '$ruangan - Meja $kode';

  List<String> _daftarKode(String ruangan) {
    if (ruangan == 'VVIP') return const ['Ruang 1', 'Ruang 2'];
    return List.generate(20, (i) => (i + 1).toString().padLeft(2, '0'));
  }

  /// Cek bentrok jam: "HH:mm - HH:mm" vs jam yang dipilih.
  bool _bentrok(String waktu) {
    final match = RegExp(r'(\d{1,2})[:.](\d{2})\s*-\s*(\d{1,2})[:.](\d{2})')
        .firstMatch(waktu);
    // Jika format tidak terbaca, anggap bentrok agar aman
    if (match == null) return true;
    final s = int.parse(match.group(1)!) * 60 + int.parse(match.group(2)!); // mulai lama
    final e = int.parse(match.group(3)!) * 60 + int.parse(match.group(4)!); // selesai lama
    final ns = _menit(_jamMulai!); // mulai baru
    final ne = _menit(_jamSelesai!); // selesai baru
    return ns < e && ne > s;
  }

  Future<void> _refreshMeja() async {
    if (_ruangan == null || _jamMulai == null || _jamSelesai == null) {
      if (mounted) setState(() => _mejaTerisi = {});
      return;
    }

    final token = ++_loadToken;
    setState(() => _loadingMeja = true);

    // Database = sumber kebenaran (data lokal tidak tahu reservasi yang sudah kedaluwarsa)
    final all = <ReservasiData>[];
    try {
      final raw = await ApiService.fetchReservations(status: null);
      all.addAll(raw.map((j) => ReservasiData.fromJson(j)));
    } catch (_) {
      // Jika gagal, anggap tidak ada data
    }

    if (!mounted || token != _loadToken) return;

    // Tanggal bisa berformat tampilan atau ISO (yyyy-MM-dd) dari database
    final tanggalOk = {
      _dateFormat.format(_selectedDate),
      _selectedDate.toIso8601String().split('T')[0],
    };
    final prefix = '$_ruangan - ';

    final terisi = <String>{};
    for (final r in all) {
      // "Menunggu Pembayaran" otomatis dihitung terisi (hanya Dibatalkan & Selesai yang dilewati)
      if (r.status == 'Dibatalkan' || r.status == 'Selesai') continue;
      if (!tanggalOk.contains(r.tanggalKedatangan)) continue;
      if (!r.ruangan.startsWith(prefix)) continue;
      if (_bentrok(r.waktu)) terisi.add(r.ruangan);
    }

    setState(() {
      _mejaTerisi = terisi;
      _loadingMeja = false;
      // Meja pilihan ternyata sudah dipesan orang lain
      if (_kodeMeja != null &&
          terisi.contains(_labelRuangan(_ruangan!, _kodeMeja!))) {
        _kodeMeja = null;
      }
    });
  }

  // ===== Menu =====
  Future<void> _pilihMenu() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const MenuListScreen()),
    );

    final summary = result ?? CartStore.instance.toSummaryString();
    if (mounted) {
      setState(() => _menuCtrl.text = summary);
    }
  }

  // ===== Keranjang =====
  Future<void> _bukaModalKeranjang() async {
    await CartCrudModal.show(context);

    final summary = CartStore.instance.toSummaryString();
    if (mounted) {
      setState(() => _menuCtrl.text = summary);
    }
  }

  // ===== Pesan =====
  Future<void> _pesan() async {
    if (_submitting) return;
    final nama = _namaCtrl.text.trim();

    if (nama.isEmpty) {
      showMessage(context, 'Nama wajib diisi!');
      return; // validasi nama
    }
    if (_jamMulai == null || _jamSelesai == null) {
      showMessage(context, 'Harap pilih tanggal dan waktu reservasi!');
      return; // validasi jadwal
    }
    if (_hariIni && _menit(_jamMulai!) <= _menit(TimeOfDay.now())) {
      showMessage(
          context, 'Jam mulai sudah lewat, pilih ulang tanggal & waktu');
      return; 
    }
    if (_jumlahOrang == null || _ruangan == null) {
      showMessage(context, 'Harap pilih jumlah orang dan ruangan!');
      return; // validassi orang & ruang
    }
    if (_kodeMeja == null) {
      showMessage(
        context,
        _ruangan == 'VVIP'
            ? 'Harap pilih ruang VVIP!'
            : 'Harap pilih kode meja!',
      );
      return; // validasi meja
    }

    final cart = CartStore.instance;
    if (cart.isEmpty) {
      showMessage(
          context, 'Pilih menu terlebih dahulu untuk menghitung pembayaran');
      return; // keranjang tidak boleh kosong
    }
    if (_ruangan == 'VVIP' && cart.totalPrice < _minSpendVvip) {
      showMessage(
        context,
        'Minimal spend VVIP ${_currency.format(_minSpendVvip)}. '
        'Pesanan kamu baru ${_currency.format(cart.totalPrice)}.',
      );
      return; // ada minimal spend
    }

    // Cek ulang ketersediaan meja
    final label = _labelRuangan(_ruangan!, _kodeMeja!);
    await _refreshMeja();
    if (!mounted) return;
    if (_kodeMeja == null || _mejaTerisi.contains(label)) {
      showMessage(
          context, 'Maaf, $label baru saja dipesan. Silakan pilih yang lain.');
      return;
    }

    final menu = _menuCtrl.text.trim();
    final total = cart.totalPrice;
    final List<Map<String, dynamic>> items = cart.items
        .map<Map<String, dynamic>>((i) => {
              'nama': i.item.name,
              'harga': i.priceNumeric,
              'jumlah': i.quantity,
              'subtotal': i.subtotal,
            })
        .toList();

    setState(() => _submitting = true);
    final created = await ApiService.createReservation(
      customerName: nama,
      roomName: label,
      tanggal: _selectedDate.toIso8601String().split('T')[0],
      waktu: _waktuText,
      jumlahOrang: _jumlahOrang!,
      totalHarga: total,
      catatan: menu.isNotEmpty ? 'Menu: $menu' : '',
      items: items,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (created['error'] != null) {
      showMessage(context, created['error'].toString());
      _refreshMeja();
      return;
    }

    final sisaDetik = (created['sisa_detik'] as num?)?.toInt() ?? 3600;
    final resv = ReservasiData(
      id: (created['id'] as num?)?.toInt(),
      namaLengkap: nama,
      tanggalKedatangan: _dateFormat.format(_selectedDate),
      waktu: _waktuText,
      listMenu: menu.isEmpty ? 'Tidak Ada' : menu,
      jumlahOrang: _jumlahOrang!,
      ruangan: label,
      status: 'Menunggu Pembayaran',
      totalHarga: total,
      items: items,
      batasBayar: DateTime.now().add(Duration(seconds: sisaDetik)),
    );
    ReservasiStore.instance.add(resv);

    _resetForm();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PembayaranScreen(reservasi: resv)),
    );
  }

  // ===== Tampilan =====
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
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
                // ===== Judul =====
                const Text(
                  'Reservasi',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.divider),
                const SizedBox(height: 12),

                // ===== Tanggal & Waktu =====
                const _Label(
                    'Tanggal & Waktu Reservasi* (jam operasional 10:00 - 19:00)'),
                _Field(
                  controller: _jadwalCtrl,
                  hint: 'Pilih tanggal & waktu...',
                  readOnly: true,
                  onTap: _pickJadwal,
                  suffix: const Icon(Icons.calendar_month, size: 20),
                ),
                const SizedBox(height: 14),

                // ===== Nama =====
                const _Label('Nama Lengkap*'),
                _Field(controller: _namaCtrl, hint: 'Nama Lengkap'),
                const SizedBox(height: 14),

                // ===== List Menu =====
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const _Label('List menu *'),
                    ListenableBuilder(
                      listenable: CartStore.instance,
                      builder: (context, _) {
                        if (CartStore.instance.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return InkWell(
                          onTap: _bukaModalKeranjang,
                          child: const Row(
                            children: [
                              Icon(Icons.edit_note,
                                  size: 16, color: AppColors.button),
                              SizedBox(width: 4),
                              Text(
                                'Kelola Keranjang (CRUD)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.button,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
                _Field(
                  controller: _menuCtrl,
                  hint: 'Klik "Menu List" untuk memilih menu makanan & minuman',
                  readOnly: true,
                  onTap: _pilihMenu,
                  suffix: IconButton(
                    icon: const Icon(Icons.shopping_cart_outlined, size: 20),
                    onPressed: _bukaModalKeranjang,
                  ),
                ),
                const SizedBox(height: 8),

                // ===== Rincian Keranjang =====
                ListenableBuilder(
                  listenable: CartStore.instance,
                  builder: (context, _) {
                    final cart = CartStore.instance;

                    if (cart.isEmpty) {
                      return PrimaryButton(
                        label: 'Menu List',
                        height: 45,
                        width: double.infinity,
                        onPressed: _pilihMenu,
                      );
                    }

                    return Container(
                      margin: const EdgeInsets.only(top: 4, bottom: 4),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.fieldBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${cart.totalCount} Menu Dipesan',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppColors.textDark,
                                ),
                              ),
                              Text(
                                _currency.format(cart.totalPrice),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: AppColors.button,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _bukaModalKeranjang,
                                  icon: const Icon(Icons.shopping_bag_outlined,
                                      size: 16),
                                  label: const Text('Tampilkan Pesanan'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.button,
                                    side: const BorderSide(
                                        color: AppColors.button),
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: PrimaryButton(
                                  label: '+ Tambah Menu',
                                  height: 38,
                                  onPressed: _pilihMenu,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // ===== Info Minimal Spend (khusus VVIP) =====
                if (_ruangan == 'VVIP')
                  ListenableBuilder(
                    listenable: CartStore.instance,
                    builder: (context, _) {
                      final total = CartStore.instance.totalPrice;
                      final kurang = _minSpendVvip - total;
                      final tercapai = kurang <= 0;
                      return Container(
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color:
                              (tercapai ? AppColors.success : AppColors.pending)
                                  .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              tercapai
                                  ? Icons.check_circle
                                  : Icons.info_outline,
                              size: 18,
                              color: tercapai
                                  ? AppColors.success
                                  : AppColors.pending,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                tercapai
                                    ? 'Minimal spend VVIP ${_currency.format(_minSpendVvip)} terpenuhi'
                                    : 'Minimal spend VVIP ${_currency.format(_minSpendVvip)}. '
                                        'Tambah pesanan ${_currency.format(kurang)} lagi.',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 18),

                // ===== Jumlah Orang (kartu grid 2x2) =====
                const _Label('Untuk Berapa Orang?*'),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 3.2,
                  children: [
                    for (final o in _opsiJumlahOrang)
                      _ChoiceCard(
                        selected: _jumlahOrang == o.label,
                        onTap: () => setState(() => _jumlahOrang = o.label),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              o.icon,
                              size: 20,
                              color: _jumlahOrang == o.label
                                  ? Colors.white
                                  : AppColors.textDark,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              o.label,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: _jumlahOrang == o.label
                                    ? Colors.white
                                    : AppColors.textDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),

                // ===== Ruangan (kartu) =====
                const _Label('Pilih Ruangan'),
                for (final r in _opsiRuangan)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _RoomCard(
                      opsi: r,
                      selected: _ruangan == r.nama,
                      extra: r.nama == 'VVIP'
                          ? 'Min. spend ${_currency.format(_minSpendVvip)}'
                          : null,
                      onTap: () {
                        if (_ruangan == r.nama) return;
                        setState(() {
                          _ruangan = r.nama;
                          _kodeMeja = null;
                          _mejaTerisi = {};
                        });
                        _refreshMeja();
                      },
                    ),
                  ),

                // ===== Kode Meja / Ruang VVIP =====
                if (_ruangan != null) ...[
                  const SizedBox(height: 10),
                  _Label(_ruangan == 'VVIP'
                      ? 'Pilih Ruang VVIP*'
                      : 'Pilih Kode Meja*'),
                  if (_jamMulai == null || _jamSelesai == null)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Pilih tanggal & waktu dulu untuk melihat meja yang tersedia.',
                        style:
                            TextStyle(fontSize: 12, color: AppColors.textMuted),
                      ),
                    )
                  else ...[
                    if (_loadingMeja)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: LinearProgressIndicator(
                          minHeight: 2,
                          color: AppColors.button,
                        ),
                      ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final kode in _daftarKode(_ruangan!))
                          _MejaChip(
                            label: kode,
                            wide: _ruangan == 'VVIP',
                            selected: _kodeMeja == kode,
                            terisi: _mejaTerisi
                                .contains(_labelRuangan(_ruangan!, kode)),
                            onTap: () => setState(() => _kodeMeja = kode),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Row(
                      children: [
                        _Legend(color: AppColors.button, text: 'Dipilih'),
                        SizedBox(width: 14),
                        _Legend(color: Color(0xFFBDBDBD), text: 'Terisi'),
                      ],
                    ),
                  ],
                ],
                const SizedBox(height: 26),

                // ===== Tombol Lanjut Bayar =====
                Center(
                  child: PrimaryButton(
                    label: 'Lanjut Bayar',
                    width: 140,
                    height: 45,
                    onPressed: () {
                      _pesan();
                    },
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

// ===== Model Opsi =====
class _OpsiOrang {
  const _OpsiOrang(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _OpsiRuangan {
  const _OpsiRuangan({
    required this.nama,
    required this.icon,
    required this.deskripsi,
  });
  final String nama;
  final IconData icon;
  final String deskripsi;
}

// ===== Widget: Label =====
class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: AppColors.textDark,
        ),
      ),
    );
  }
}

// ===== Widget: Field Input =====
class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    this.readOnly = false,
    this.onTap,
    this.suffix,
  });

  final TextEditingController controller;
  final String hint;
  final bool readOnly;
  final VoidCallback? onTap;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      onTap: onTap,
      style: const TextStyle(color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: hint,
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.fieldBg,
        isDense: true,
        contentPadding: const EdgeInsets.all(12),
        border: InputBorder.none,
      ),
    );
  }
}

// ===== Widget: Kartu Pilihan (jumlah orang) =====
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.button : AppColors.fieldBg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Center(child: child),
      ),
    );
  }
}

// ===== Widget: Kartu Ruangan =====
class _RoomCard extends StatelessWidget {
  const _RoomCard({
    required this.opsi,
    required this.selected,
    required this.onTap,
    this.extra,
  });

  final _OpsiRuangan opsi;
  final bool selected;
  final VoidCallback onTap;
  final String? extra;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.button.withValues(alpha: 0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.button : AppColors.divider,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.fieldBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(opsi.icon, color: AppColors.button),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    opsi.nama,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    opsi.deskripsi,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textMuted),
                  ),
                  if (extra != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      extra!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.button,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? AppColors.button : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}

// ===== Widget: Chip Kode Meja =====
class _MejaChip extends StatelessWidget {
  const _MejaChip({
    required this.label,
    required this.selected,
    required this.terisi,
    required this.onTap,
    this.wide = false,
  });

  final String label;
  final bool selected;
  final bool terisi;
  final bool wide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    if (terisi) {
      bg = const Color(0xFFE0E0E0);
      fg = const Color(0xFF9E9E9E);
    } else if (selected) {
      bg = AppColors.button;
      fg = Colors.white;
    } else {
      bg = AppColors.fieldBg;
      fg = AppColors.textDark;
    }

    return SizedBox(
      width: wide ? 110 : 52,
      height: 40,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: terisi ? null : onTap,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: fg,
                decoration: terisi ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ===== Widget: Legenda =====
class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(text,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
      ],
    );
  }
}
