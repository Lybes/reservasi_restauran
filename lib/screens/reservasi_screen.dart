import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/cart_store.dart';
import '../data/reservasi_store.dart';
import '../models/reservasi_data.dart';
import '../services/api_service.dart';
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
  static const _accent = Color(0xFF9A4A32);
  static const _ink = Color(0xFF2B2420);
  static const _muted = Color(0xFF8C8178);
  static const _line = Color(0xFFE9E1D8);
  static const _canvas = Color(0xFFF7F1E8);
  static const _field = Color(0xFFFBF9F6);
  static const _selected = Color(0xFFF4E8E3);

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
  final _jadwalCtrl = TextEditingController();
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

  // ===== Jadwal =====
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
    _refreshMeja();
  }

  // ===== Ketersediaan Meja =====
  String _labelRuangan(String ruangan, String kode) =>
      ruangan == 'VVIP' ? 'VVIP - $kode' : '$ruangan - Meja $kode';

  List<String> _daftarKode(String ruangan) {
    if (ruangan == 'VVIP') return const ['Ruang 1', 'Ruang 2'];
    return List.generate(20, (i) => (i + 1).toString().padLeft(2, '0'));
  }

  bool _bentrok(String waktu) {
    final match = RegExp(r'(\d{1,2})[:.](\d{2})\s*-\s*(\d{1,2})[:.](\d{2})')
        .firstMatch(waktu);
    if (match == null) return true;
    final s = int.parse(match.group(1)!) * 60 + int.parse(match.group(2)!);
    final e = int.parse(match.group(3)!) * 60 + int.parse(match.group(4)!);
    final ns = _menit(_jamMulai!);
    final ne = _menit(_jamSelesai!);
    return ns < e && ne > s;
  }

  Future<void> _refreshMeja() async {
    if (_ruangan == null || _jamMulai == null || _jamSelesai == null) {
      if (mounted) setState(() => _mejaTerisi = {});
      return;
    }

    final token = ++_loadToken;
    setState(() => _loadingMeja = true);

    final all = <ReservasiData>[];
    try {
      final raw = await ApiService.fetchReservations(status: null);
      all.addAll(raw.map((j) => ReservasiData.fromJson(j)));
    } catch (_) {}

    if (!mounted || token != _loadToken) return;

    final tanggalOk = {
      _dateFormat.format(_selectedDate),
      _selectedDate.toIso8601String().split('T')[0],
    };
    final prefix = '$_ruangan - ';

    final terisi = <String>{};
    for (final r in all) {
      if (r.status == 'Dibatalkan' || r.status == 'Selesai') continue;
      if (!tanggalOk.contains(r.tanggalKedatangan)) continue;
      if (!r.ruangan.startsWith(prefix)) continue;
      if (_bentrok(r.waktu)) terisi.add(r.ruangan);
    }

    setState(() {
      _mejaTerisi = terisi;
      _loadingMeja = false;
      if (_kodeMeja != null &&
          terisi.contains(_labelRuangan(_ruangan!, _kodeMeja!))) {
        _kodeMeja = null;
      }
    });
  }

  // ===== Menu & Keranjang =====
  Future<void> _pilihMenu() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const MenuListScreen()),
    );

    final summary = result ?? CartStore.instance.toSummaryString();
    if (mounted) {
      setState(() => _menuCtrl.text = summary);
    }
  }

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
      return;
    }
    if (_jamMulai == null || _jamSelesai == null) {
      showMessage(context, 'Harap pilih tanggal dan waktu reservasi!');
      return;
    }
    if (_hariIni && _menit(_jamMulai!) <= _menit(TimeOfDay.now())) {
      showMessage(
          context, 'Jam mulai sudah lewat, pilih ulang tanggal & waktu');
      return;
    }
    if (_jumlahOrang == null || _ruangan == null) {
      showMessage(context, 'Harap pilih jumlah orang dan ruangan!');
      return;
    }
    if (_kodeMeja == null) {
      showMessage(
        context,
        _ruangan == 'VVIP'
            ? 'Harap pilih ruang VVIP!'
            : 'Harap pilih kode meja!',
      );
      return;
    }

    final cart = CartStore.instance;
    if (cart.isEmpty) {
      showMessage(
          context, 'Pilih menu terlebih dahulu untuk menghitung pembayaran');
      return;
    }
    if (_ruangan == 'VVIP' && cart.totalPrice < _minSpendVvip) {
      showMessage(
        context,
        'Minimal spend VVIP ${_currency.format(_minSpendVvip)}. '
        'Pesanan kamu baru ${_currency.format(cart.totalPrice)}.',
      );
      return;
    }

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
    final items = cart.items
        .map((i) => {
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
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PembayaranScreen(reservasi: resv)),
    );
  }

  // ===== Tampilan =====
  @override
  Widget build(BuildContext context) {
    final codes = _ruangan == null ? const <String>[] : _daftarKode(_ruangan!);

    return Scaffold(
      backgroundColor: _canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.event_available_rounded,
                      color: _accent,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TABEBUYA RESTAURANT',
                          style: TextStyle(
                            color: _accent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.4,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Buat reservasi',
                          style: TextStyle(
                            color: _ink,
                            fontFamily: 'serif',
                            fontSize: 27,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Pilih waktu, ruangan, dan menu untuk kunjunganmu.',
                style: TextStyle(color: _muted, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _line),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Label(
                      'Tanggal & Waktu Reservasi* (jam operasional 10:00 - 19:00)',
                    ),
                    _Field(
                      controller: _jadwalCtrl,
                      hint: 'Pilih tanggal & waktu...',
                      readOnly: true,
                      onTap: _pickJadwal,
                      suffix: const Icon(Icons.calendar_month, size: 20),
                    ),
                    const SizedBox(height: 14),

                    const _Label('Nama Lengkap*'),
                    _Field(controller: _namaCtrl, hint: 'Nama Lengkap'),
                    const SizedBox(height: 14),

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
                                      size: 16, color: _accent),
                                  SizedBox(width: 4),
                                  Text(
                                    'Kelola Keranjang',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: _accent,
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
                      hint: 'Pilih menu makanan & minuman',
                      readOnly: true,
                      onTap: _pilihMenu,
                      suffix: IconButton(
                        icon: const Icon(Icons.shopping_cart_outlined, size: 20),
                        onPressed: _bukaModalKeranjang,
                      ),
                    ),
                    const SizedBox(height: 8),

                    ListenableBuilder(
                      listenable: CartStore.instance,
                      builder: (context, _) {
                        final cart = CartStore.instance;
                        if (cart.isEmpty) {
                          return SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed: _pilihMenu,
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Pilih menu'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _accent,
                                side: const BorderSide(color: _line),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          );
                        }

                        return Container(
                          margin: const EdgeInsets.only(top: 4, bottom: 4),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _field,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _line),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${cart.totalCount} Menu Dipesan',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: _ink,
                                    ),
                                  ),
                                  Text(
                                    _currency.format(cart.totalPrice),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: _accent,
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
                                      icon: const Icon(
                                          Icons.shopping_bag_outlined,
                                          size: 16),
                                      label: const Text('Kelola'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: _accent,
                                        side: const BorderSide(color: _accent),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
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

                    const SizedBox(height: 18),
                    const _Label('Untuk Berapa Orang?*'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final o in _opsiJumlahOrang)
                          ChoiceChip(
                            label: Text(o.label),
                            avatar: Icon(o.icon, size: 18),
                            selected: _jumlahOrang == o.label,
                            onSelected: (_) =>
                                setState(() => _jumlahOrang = o.label),
                            showCheckmark: false,
                            labelStyle: TextStyle(
                              color: _jumlahOrang == o.label ? _accent : _ink,
                              fontWeight: _jumlahOrang == o.label
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                            backgroundColor: _field,
                            selectedColor: _selected,
                            side: BorderSide(
                              color: _jumlahOrang == o.label ? _accent : _line,
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 18),
                    const _Label('Pilih Ruangan*'),
                    Column(
                      children: [
                        for (final r in _opsiRuangan) ...[
                          _RuanganTile(
                            opsi: r,
                            selected: _ruangan == r.nama,
                            extra: r.nama == 'VVIP'
                                ? 'Min. spend ${_currency.format(_minSpendVvip)}'
                                : null,
                            onTap: () {
                              setState(() {
                                _ruangan = r.nama;
                                _kodeMeja = null;
                              });
                              _refreshMeja();
                            },
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),

                    if (_ruangan != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _Label(
                            _ruangan == 'VVIP'
                                ? 'Pilih Ruang VVIP*'
                                : 'Pilih Nomor Meja*',
                          ),
                          if (_loadingMeja)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _accent,
                              ),
                            ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final code in codes) ...[
                            Builder(
                              builder: (_) {
                                final fullLabel =
                                    _labelRuangan(_ruangan!, code);
                                final terisi = _mejaTerisi.contains(fullLabel);
                                return _MejaChip(
                                  label: code,
                                  selected: _kodeMeja == code,
                                  terisi: terisi,
                                  wide: _ruangan == 'VVIP',
                                  onTap: terisi
                                      ? () => showMessage(
                                            context,
                                            '$fullLabel sudah terisi di jam tersebut',
                                          )
                                      : () => setState(() => _kodeMeja = code),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ],

                    const SizedBox(height: 26),
                    Center(
                      child: PrimaryButton(
                        label: _submitting ? 'Memproses...' : 'Pesan',
                        width: 150,
                        height: 45,
                        onPressed: _submitting ? null : _pesan,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: const TextStyle(
          color: _ReservasiScreenState._ink,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    this.readOnly = false,
    this.onTap,
    this.suffix,
    this.prefixIcon,
  });

  final TextEditingController controller;
  final String hint;
  final bool readOnly;
  final VoidCallback? onTap;
  final Widget? suffix;
  final IconData? prefixIcon;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      onTap: onTap,
      style: const TextStyle(color: _ReservasiScreenState._ink, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: _ReservasiScreenState._muted),
        prefixIcon: prefixIcon == null
            ? null
            : Icon(prefixIcon, color: _ReservasiScreenState._muted, size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: _ReservasiScreenState._field,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _ReservasiScreenState._line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: _ReservasiScreenState._accent,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

class _RuanganTile extends StatelessWidget {
  const _RuanganTile({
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
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? _ReservasiScreenState._selected : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? _ReservasiScreenState._accent
                : _ReservasiScreenState._line,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _ReservasiScreenState._field,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(opsi.icon, color: _ReservasiScreenState._accent),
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
                      color: _ReservasiScreenState._ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    opsi.deskripsi,
                    style: const TextStyle(
                      fontSize: 12,
                      color: _ReservasiScreenState._muted,
                    ),
                  ),
                  if (extra != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      extra!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _ReservasiScreenState._accent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected
                  ? _ReservasiScreenState._accent
                  : _ReservasiScreenState._muted,
            ),
          ],
        ),
      ),
    );
  }
}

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
    final Color border;

    if (terisi) {
      bg = const Color(0xFFECE7E2);
      fg = _ReservasiScreenState._muted;
      border = _ReservasiScreenState._line;
    } else if (selected) {
      bg = _ReservasiScreenState._selected;
      fg = _ReservasiScreenState._accent;
      border = _ReservasiScreenState._accent;
    } else {
      bg = _ReservasiScreenState._field;
      fg = _ReservasiScreenState._ink;
      border = _ReservasiScreenState._line;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        width: wide ? 110 : 54,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border, width: selected ? 1.5 : 1),
        ),
        child: Text(
          terisi ? '$label (Penuh)' : label,
          style: TextStyle(
            color: fg,
            fontSize: 12,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}