import '../widgets/reservation_photo.dart';
import '../widgets/restaurant_layout.dart';
import '../theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/cart_store.dart';
import '../widgets/catalog_list.dart';

import '../services/api_service.dart';
import '../utils/ui.dart';
import '../widgets/cart_crud_modal.dart';
import 'konfirmasi_screen.dart';
import 'menu_list_screen.dart';

/// Padanan ReservasiFragment + fragment_reservasi.xml.
class ReservasiScreen extends StatefulWidget {
  const ReservasiScreen({super.key, required this.selectedRoom});
  final ValueNotifier<int?> selectedRoom;

  @override
  State<ReservasiScreen> createState() => _ReservasiScreenState();
}

class _ReservasiScreenState extends State<ReservasiScreen> {
  static const _accent = AppColors.primary;
  static const _ink = AppColors.textDark;
  static const _muted = AppColors.textMuted;
  static const _line = AppColors.divider;
  static const _canvas = AppColors.pageBg;
  static const _field = AppColors.pageBg;
  static const _selected = AppColors.fieldBg;

  int? _guests;
  String? _arrival;
  late var _arrivalTimes = ApiService.fetchArrivalTimes();

  void _roomChanged() => setState(() => _guests = null);
  bool _submitting = false;

  final _dateFormat = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
  final _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

  final _tanggalCtrl = TextEditingController();
  final _namaCtrl = TextEditingController();
  final _menuCtrl = TextEditingController();

  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _resetForm(notify: false);
    widget.selectedRoom.addListener(_roomChanged);
    _prefillName();
  }

  Future<void> _prefillName() async {
    final name = await ApiService.currentUserNama();
    if (name != null && name.isNotEmpty && mounted) {
      setState(() => _namaCtrl.text = name);
    }
  }

  @override
  void dispose() {
    _tanggalCtrl.dispose();
    widget.selectedRoom.removeListener(_roomChanged);
    _namaCtrl.dispose();
    _menuCtrl.dispose();
    super.dispose();
  }

  void _resetForm({bool notify = true}) {
    void apply() {
      _selectedDate = DateTime.now();
      _tanggalCtrl.text = _dateFormat.format(_selectedDate);
      _arrival = null;
      _menuCtrl.clear();
      _guests = null;
      if (notify) widget.selectedRoom.value = null;
      CartStore.instance.clear();
    }

    if (notify) {
      setState(apply);
    } else {
      apply();
    }
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _tanggalCtrl.text = _dateFormat.format(picked);
      });
    }
  }

  /// Buka halaman pemilihan menu
  Future<void> _pilihMenu() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const MenuListScreen()),
    );

    // Otomatis isi ke field list menu dari keranjang pesanan
    final summary = result ?? CartStore.instance.toSummaryString();
    if (mounted) {
      setState(() {
        _menuCtrl.text = summary;
      });
    }
  }

  /// Buka Modal Keranjang dengan fungsi CRUD lengkap
  Future<void> _bukaModalKeranjang() async {
    await CartCrudModal.show(context);
    // Setelah modal CRUD selesai, update langsung field list menu
    final summary = CartStore.instance.toSummaryString();
    if (mounted) {
      setState(() {
        _menuCtrl.text = summary;
      });
    }
  }

  Future<void> _pesan() async {
    if (_submitting) return;
    final roomId = widget.selectedRoom.value;
    final nama = _namaCtrl.text.trim();
    final tanggal = _tanggalCtrl.text.trim();
    final waktu = _arrival;

    final guests = _guests;
    if (guests == null || guests < 1 || roomId == null) {
      showMessage(context, 'Harap pilih jumlah pelanggan dan ruangan!');
      return;
    }
    if (nama.isEmpty || tanggal.isEmpty || waktu == null) {
      showMessage(context, 'Nama, Tanggal, dan Waktu wajib diisi!');
      return;
    }

    final menu = _menuCtrl.text.trim();
    final cart = CartStore.instance;

    setState(() => _submitting = true);
    final saved = await ApiService.createReservation(
      customerName: nama,
      roomId: roomId,
      tanggal: _selectedDate.toIso8601String().split('T')[0],
      waktu: waktu,
      jumlahOrang: guests.toString(),
      catatan: menu,
      items: cart.items
          .map((entry) =>
              {'menu_item_id': entry.item.id, 'jumlah': entry.quantity})
          .toList(),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (!saved) {
      showMessage(context,
          'Reservasi gagal disimpan. Periksa jadwal dan pilihan Anda.');
      return;
    }
    _resetForm();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const KonfirmasiScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvas,
      body: SafeArea(
          child: Center(
              child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const RestaurantBanner(
                  title: 'Buat reservasi', photo: 'vvip.png'),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white),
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
                    const _SectionTitle(
                      icon: Icons.schedule_rounded,
                      title: 'Detail kunjungan',
                      subtitle: 'Tentukan jadwal dan data pemesan.',
                    ),
                    const SizedBox(height: 18),
                    const _Label('Tanggal reservasi'),
                    _Field(
                      controller: _tanggalCtrl,
                      hint: 'Pilih tanggal',
                      readOnly: true,
                      onTap: _pickDate,
                      prefixIcon: Icons.calendar_month_outlined,
                      suffix:
                          const Icon(Icons.expand_more_rounded, color: _muted),
                    ),
                    const SizedBox(height: 14),
                    const _Label('Waktu kedatangan'),
                    const Text('Kedatangan 12.00–22.00 · Durasi reservasi 2 jam',
                        style: TextStyle(color: _muted, fontSize: 12)),
                    FutureBuilder<List<String>>(
                      future: _arrivalTimes,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return TextButton.icon(
                            onPressed: () => setState(() =>
                                _arrivalTimes = ApiService.fetchArrivalTimes()),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Muat ulang waktu kedatangan'),
                          );
                        }
                        final times = snapshot.data ?? const <String>[];
                        return DropdownButton<String>(
                          isExpanded: true,
                          value: _arrival,
                          hint: Text(snapshot.hasData
                              ? 'Pilih waktu kedatangan'
                              : 'Memuat jadwal…'),
                          items: [
                            for (final time in times)
                              DropdownMenuItem(value: time, child: Text(time))
                          ],
                          onChanged: (value) =>
                              setState(() => _arrival = value),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    const _Label('Nama pemesan'),
                    _Field(
                      controller: _namaCtrl,
                      hint: 'Nama lengkap',
                      prefixIcon: Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 22),
                    const Divider(height: 1, color: _line),
                    const SizedBox(height: 20),
                    const _SectionTitle(
                      icon: Icons.groups_2_outlined,
                      title: 'Atur tempat duduk',
                      subtitle:
                          'Pilih ruangan, lalu tentukan jumlah pelanggan.',
                    ),
                    const SizedBox(height: 16),
                    const _Label('Ruangan pilihan'),
                    CatalogList(
                      load: () => ApiService.fetchRooms(reportError: true),
                      empty: 'Belum ada ruangan untuk dipesan.',
                      builder: (rooms) => ValueListenableBuilder<int?>(
                          valueListenable: widget.selectedRoom,
                          builder: (context, selected, _) {
                            final room = rooms
                                .where((r) => r['id'] == selected)
                                .firstOrNull;
                            final capacity = int.tryParse(
                                    room?['kapasitas'].toString() ?? '') ??
                                0;
                            return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CatalogWrap(minWidth: 220, children: [
                                    for (final room in rooms)
                                      ChoiceChip(
                                        showCheckmark: false,
                                        selected: selected == room['id'],
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(16)),
                                        label: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              ReservationPhoto(
                                                  room['gambar']?.toString(),
                                                  aspectRatio: 16 / 9),
                                              const SizedBox(height: 8),
                                              Row(children: [
                                                Expanded(
                                                    child: Text(
                                                        room['nama_ruangan']
                                                            .toString(),
                                                        style: const TextStyle(
                                                            fontWeight:
                                                                FontWeight
                                                                    .w600))),
                                                Icon(
                                                    selected == room['id']
                                                        ? Icons.check_circle
                                                        : Icons
                                                            .radio_button_unchecked,
                                                    size: 20),
                                              ]),
                                              Text(
                                                  "${_currency.format(num.parse(room['harga_per_jam'].toString()))}/jam"),
                                            ]),
                                        onSelected: (_) => widget.selectedRoom
                                            .value = room['id'] as int,
                                      ),
                                  ]),
                                  const SizedBox(height: 16),
                                  const _Label('Jumlah pelanggan'),
                                  DropdownButton<int>(
                                    isExpanded: true,
                                    value: _guests,
                                    hint: Text(selected == null
                                        ? 'Pilih ruangan terlebih dahulu'
                                        : 'Pilih jumlah pelanggan'),
                                    items: [
                                      for (int count = 1;
                                          count <= capacity;
                                          count++)
                                        DropdownMenuItem(
                                            value: count,
                                            child: Text('$count pelanggan'))
                                    ],
                                    onChanged: capacity == 0
                                        ? null
                                        : (value) =>
                                            setState(() => _guests = value),
                                  ),
                                ]);
                          }),
                    ),
                    const SizedBox(height: 22),
                    const Divider(height: 1, color: _line),
                    const SizedBox(height: 20),
                    const _SectionTitle(
                      icon: Icons.restaurant_menu_rounded,
                      title: 'Menu pilihan',
                      subtitle: 'Menu bisa ditambahkan sekarang atau nanti.',
                    ),
                    const SizedBox(height: 16),
                    _Field(
                      controller: _menuCtrl,
                      hint: 'Pilih makanan dan minuman',
                      readOnly: true,
                      onTap: _pilihMenu,
                      prefixIcon: Icons.restaurant_outlined,
                      suffix: IconButton(
                        tooltip: 'Buka keranjang',
                        icon: const Icon(
                          Icons.shopping_bag_outlined,
                          color: _accent,
                        ),
                        onPressed: _bukaModalKeranjang,
                      ),
                    ),
                    const SizedBox(height: 10),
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
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _field,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _line),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${cart.totalCount} item dipilih',
                                      style: const TextStyle(
                                        color: _ink,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _currency.format(cart.totalPrice),
                                    style: const TextStyle(
                                      color: _accent,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _bukaModalKeranjang,
                                      icon: const Icon(
                                        Icons.shopping_bag_outlined,
                                        size: 18,
                                      ),
                                      label: const Text('Keranjang'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: _accent,
                                        side: const BorderSide(color: _line),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 11,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: FilledButton.icon(
                                      onPressed: _pilihMenu,
                                      icon: const Icon(Icons.add_rounded,
                                          size: 18),
                                      label: const Text('Tambah menu'),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: _accent,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 11,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _selected,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 20,
                            color: _accent,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Reservasi akan dikonfirmasi oleh pihak restoran setelah pesanan dikirim.',
                              style: TextStyle(
                                color: _ink,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton.icon(
                        onPressed: _submitting ? null : _pesan,
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const Text(
                          'Kirim reservasi',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: _accent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ))),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _ReservasiScreenState._selected,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: _ReservasiScreenState._accent, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ReservasiScreenState._ink,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: _ReservasiScreenState._muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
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
