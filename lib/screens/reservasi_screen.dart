import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/cart_store.dart';
import '../models/reservation_policy.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../utils/ui.dart';
import '../widgets/cart_crud_modal.dart';
import '../widgets/catalog_list.dart';
import '../widgets/reservation_photo.dart';
import 'main_screen.dart';
import 'menu_list_screen.dart';
import 'pembayaran_screen.dart';

const _accent = Color(0xFF983F2A);
const _canvas = Color(0xFFF5EFE6);
const _field = Color(0xFFFAF7F3);
const _selected = Color(0xFFF4E6DF);
const _line = Color(0xFFE4D8CC);

class ReservasiScreen extends StatefulWidget {
  const ReservasiScreen({super.key, required this.selectedRoom});

  final ValueNotifier<int?> selectedRoom;

  @override
  State<ReservasiScreen> createState() => _ReservasiScreenState();
}

class _ReservasiScreenState extends State<ReservasiScreen> {
  final _cart = CartStore.instance;
  final _dateFormat = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
  final _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
  final _dateController = TextEditingController();
  final _nameController = TextEditingController();
  final _menuController = TextEditingController();

  var _rooms = <Map<String, dynamic>>[];
  DateTime? _date;
  String? _arrival;
  GuestGroup? _guests;
  int? _table;
  int? _vvipRoom;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _cart.clear();
    _cart.addListener(_cartChanged);
    widget.selectedRoom.addListener(_roomChanged);
    _prefillName();
  }

  @override
  void dispose() {
    widget.selectedRoom.removeListener(_roomChanged);
    _cart.removeListener(_cartChanged);
    _dateController.dispose();
    _nameController.dispose();
    _menuController.dispose();
    super.dispose();
  }

  Future<void> _prefillName() async {
    final name = await ApiService.currentUserNama();
    if (mounted && _nameController.text.isEmpty && name != null) {
      _nameController.text = name;
    }
  }

  Map<String, dynamic>? get _currentRoom {
    final selected = widget.selectedRoom.value;
    if (selected == null) return null;
    return _rooms.where((room) => _roomId(room) == selected).firstOrNull;
  }

  int? _roomId(Map<String, dynamic> room) =>
      int.tryParse(room['id'].toString());

  String _roomName(Map<String, dynamic> room) =>
      (room['nama_ruangan'] ?? 'Ruangan').toString();

  String? _roomImage(Map<String, dynamic> room) => room['gambar']?.toString();

  bool _isVvip(Map<String, dynamic> room) =>
      ReservationPolicy.isVvip(_roomName(room), image: _roomImage(room));

  bool _needsTable(Map<String, dynamic> room) =>
      ReservationPolicy.hasTableCodes(_roomName(room), image: _roomImage(room));

  String? _roomDescription(Map<String, dynamic> room) {
    if (_isVvip(room)) return 'Privat & eksklusif';
    if (ReservationPolicy.isOutdoor(_roomName(room), image: _roomImage(room))) {
      return 'Udara terbuka';
    }
    if (_needsTable(room)) return 'Ber-AC & nyaman';
    return room['deskripsi']?.toString();
  }

  bool _canSelectRoom(Map<String, dynamic> room) {
    final capacity = int.tryParse(room['kapasitas'].toString());
    return _roomId(room) != null &&
        (capacity == null || (_guests?.minimum ?? 1) <= capacity) &&
        ReservationPolicy.meetsMinimumSpend(_roomName(room), _cart.totalPrice,
            image: _roomImage(room));
  }

  void _roomChanged() {
    final room = _currentRoom;
    if (room != null && !_canSelectRoom(room)) {
      widget.selectedRoom.value = null;
      return;
    }
    setState(() {
      _table = null;
      _vvipRoom = null;
    });
  }

  void _cartChanged() {
    _menuController.text = _cart.toSummaryString();
    final room = _currentRoom;
    if (room != null && !_canSelectRoom(room)) {
      widget.selectedRoom.value = null;
    } else {
      setState(() {});
    }
  }

  void _selectGuests(GuestGroup group) {
    setState(() => _guests = group);
    final room = _currentRoom;
    if (room != null && !_canSelectRoom(room)) {
      widget.selectedRoom.value = null;
    }
  }

  Future<List<Map<String, dynamic>>> _loadRooms() async {
    final rows = await ApiService.fetchRooms(reportError: true);
    final rooms = rows.where((room) => _roomId(room) != null);
    final sorted = [
      ...rooms.where(_isVvip),
      ...rooms.where((room) => !_isVvip(room))
    ];
    if (!mounted) return sorted;
    setState(() => _rooms = sorted);
    final room = _currentRoom;
    if (widget.selectedRoom.value != null &&
        (room == null || !_canSelectRoom(room))) {
      widget.selectedRoom.value = null;
    }
    return sorted;
  }

  Future<void> _pickDate() async {
    final jakarta = DateTime.now().toUtc().add(const Duration(hours: 7));
    final today = DateTime(jakarta.year, jakarta.month, jakarta.day);
    final current = _date;
    final picked = await showDatePicker(
      context: context,
      initialDate: current == null || current.isBefore(today) ? today : current,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (!mounted || picked == null) return;

    final day = DateFormat('yyyy-MM-dd').format(picked);
    List<int> availableHours() => ReservationPolicy.arrivalHours
        .where((hour) =>
            ApiService.isFutureArrival(day, ReservationPolicy.formatHour(hour)))
        .toList();
    var available = availableHours();
    final previous = DateUtils.isSameDay(_date, picked) ? _arrival : null;
    final selectedHour = int.tryParse(previous?.split(':').first ?? '');
    _date = picked;
    _setArrival(available.contains(selectedHour) ? previous : null);
    if (available.isEmpty) {
      showMessage(context, 'Tidak ada jam tersisa. Pilih tanggal lain.');
      return;
    }

    var initial = TimeOfDay(
      hour: selectedHour != null && available.contains(selectedHour)
          ? selectedHour
          : available.first,
      minute: 0,
    );
    var title = 'JAM MULAI';
    while (mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: initial,
        orientation: MediaQuery.sizeOf(context).width >= 680
            ? Orientation.landscape
            : Orientation.portrait,
        helpText: title,
        cancelText: 'Batal',
        confirmText: 'OKE',
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: TimePickerTheme(
            data: const TimePickerThemeData(
              backgroundColor: Color(0xFFE3E8EE),
              dialBackgroundColor: Color(0xFFDEE4EC),
              dialHandColor: Color(0xFF246184),
            ),
            child: child!,
          ),
        ),
      );
      if (!mounted || time == null) return;

      final formatted = ReservationPolicy.formatHour(time.hour);
      available = availableHours();
      if (time.minute == 0 && available.contains(time.hour)) {
        _setArrival(formatted);
        return;
      }
      if (available.isEmpty) {
        _setArrival(null);
        showMessage(context, 'Tidak ada jam tersisa. Pilih tanggal lain.');
        return;
      }

      initial = time;
      final first = ReservationPolicy.formatHour(available.first);
      final last = ReservationPolicy.formatHour(available.last);
      title = 'Pilih jam $first–$last dengan menit 00';
    }
  }

  void _setArrival(String? time) {
    _arrival = time;
    final date = _dateFormat.format(_date!);
    _dateController.text = time == null
        ? date
        : '$date · $time - ${ReservationPolicy.endTimeFor(time)}';
  }

  void _chooseMenu() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MenuListScreen()),
    );
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final room = _currentRoom;
    final name = _nameController.text.trim();
    final date = _date;
    final arrival = _arrival;
    final guests = _guests;

    if (name.isEmpty || date == null || arrival == null) {
      showMessage(context, 'Isi nama serta tanggal & waktu reservasi.');
      return;
    }
    if (guests == null || room == null || !_canSelectRoom(room)) {
      showMessage(context, 'Pilih jumlah pelanggan dan ruangan.');
      return;
    }
    if (_needsTable(room) && _table == null) {
      showMessage(context, 'Pilih nomor meja.');
      return;
    }
    if (_isVvip(room) && _vvipRoom == null) {
      showMessage(context, 'Pilih Ruang 1 atau Ruang 2 untuk VVIP.');
      return;
    }

    setState(() => _submitting = true);
    final saved = await ApiService.createReservation(
      customerName: name,
      roomId: _roomId(room)!,
      tanggal: DateFormat('yyyy-MM-dd').format(date),
      waktu: arrival,
      guests: guests,
      table: _table,
      vvipRoom: _vvipRoom,
      catatan: _cart.toSummaryString(),
      items: [
        for (final entry in _cart.items)
          {'menu_item_id': entry.item.id, 'jumlah': entry.quantity},
      ],
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (saved == null) {
      showMessage(context,
          'Reservasi gagal disimpan. Periksa jadwal, ruangan, dan total menu.');
      return;
    }

    _date = null;
    _arrival = null;
    _guests = null;
    _table = null;
    _vvipRoom = null;
    _dateController.clear();
    widget.selectedRoom.value = null;
    _cart.clear();
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PembayaranScreen(reservasi: saved)),
    );
    if (!mounted || completed != true) return;
    MainScreen.of(context).goToTab(MainScreenState.tabRiwayat);
    showMessage(
      context,
      saved.totalHarga > 0
          ? 'Bukti terkirim dan menunggu verifikasi admin.'
          : 'Reservasi terkirim dan menunggu konfirmasi admin.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 720;
    const guestIcons = [
      Icons.person,
      Icons.group,
      Icons.groups,
      Icons.groups_2,
    ];
    final room = _currentRoom;
    final hasTable = room != null && _canSelectRoom(room) && _needsTable(room);
    final hasVvip = room != null && _canSelectRoom(room) && _isVvip(room);
    return Scaffold(
      backgroundColor: _canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(wide ? 28 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _ReservationHeading(),
              const SizedBox(height: 24),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: _line),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0F614632),
                      blurRadius: 26,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: EdgeInsets.all(wide ? 24 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Label(
                        'Tanggal & Waktu Reservasi* (jam operasional '
                        '${ReservationPolicy.formatHour(ReservationPolicy.openingHour)} - '
                        '${ReservationPolicy.formatHour(ReservationPolicy.closingHour)})',
                      ),
                      _Field(
                        controller: _dateController,
                        hint: 'Pilih tanggal dan waktu',
                        readOnly: true,
                        onTap: _pickDate,
                        suffix: const Icon(Icons.calendar_month_outlined),
                      ),
                      const SizedBox(height: 16),
                      const _Label('Nama Lengkap*'),
                      _Field(
                        controller: _nameController,
                        hint: 'Masukkan nama lengkap',
                      ),
                      const SizedBox(height: 16),
                      const _Label('List Menu'),
                      _Field(
                        controller: _menuController,
                        hint: 'Pilih menu makanan & minuman',
                        readOnly: true,
                        onTap: _chooseMenu,
                        suffix: IconButton(
                          onPressed: () => CartCrudModal.show(context),
                          tooltip: 'Buka keranjang',
                          icon: const Icon(Icons.shopping_cart_outlined),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _chooseMenu,
                        icon: const Icon(Icons.add, size: 19),
                        label:
                            Text(_cart.isEmpty ? 'Pilih menu' : 'Tambah menu'),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFFF6EFEB),
                          foregroundColor: _accent,
                          side: const BorderSide(color: _line),
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      if (_cart.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                              'Total menu ${_currency.format(_cart.totalPrice)}'),
                        ),
                      ],
                      const SizedBox(height: 20),
                      const _Label('Untuk Berapa Orang?*'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final group in GuestGroup.values)
                            _choice(
                              label: group == GuestGroup.large
                                  ? '10+ orang'
                                  : '${group.label} orang',
                              selected: _guests == group,
                              avatar: Icon(guestIcons[group.index],
                                  color: AppColors.primary, size: 17),
                              onSelected: () => _selectGuests(group),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const _Label('Pilih Ruangan*'),
                      CatalogList(
                        load: _loadRooms,
                        empty: 'Belum ada ruangan untuk dipesan.',
                        builder: (rooms) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 8,
                          children: [
                            for (final choice in rooms)
                              _RoomPhotoChoice(
                                key: ValueKey(
                                    'pilih-ruangan-${_roomId(choice)}'),
                                name: _roomName(choice),
                                image: _roomImage(choice),
                                description: _roomDescription(choice),
                                minimumSpend: _isVvip(choice)
                                    ? 'Min. spend ${_currency.format(ReservationPolicy.vvipMinimum)}'
                                    : null,
                                selected: _roomId(choice) ==
                                    widget.selectedRoom.value,
                                onTap: _canSelectRoom(choice)
                                    ? () => widget.selectedRoom.value =
                                        _roomId(choice)
                                    : null,
                              ),
                          ],
                        ),
                      ),
                      if (hasTable) ...[
                        const SizedBox(height: 18),
                        const _Label('Pilih Nomor Meja*'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (var number = 1;
                                number <= ReservationPolicy.tableCount;
                                number++)
                              _choice(
                                label: ReservationPolicy.tableCode(number),
                                selected: _table == number,
                                onSelected: () =>
                                    setState(() => _table = number),
                              ),
                          ],
                        ),
                      ],
                      if (hasVvip) ...[
                        const SizedBox(height: 18),
                        const _Label('Pilih Ruang VVIP*'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final number in ReservationPolicy.vvipRooms)
                              _choice(
                                label: 'Ruang $number',
                                selected: _vvipRoom == number,
                                onSelected: () =>
                                    setState(() => _vvipRoom = number),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 24),
                      Center(
                        child: FilledButton(
                          onPressed: _submitting ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF2084A9),
                            foregroundColor: Colors.white,
                            minimumSize: const Size(150, 46),
                          ),
                          child: Text(_submitting ? 'Mengirim…' : 'Pesan'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _choice({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
    Widget? avatar,
  }) {
    return ChoiceChip(
      label: Text(label),
      avatar: avatar,
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      backgroundColor: _field,
      selectedColor: _selected,
      side: BorderSide(color: selected ? _accent : _line),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }
}

class _ReservationHeading extends StatelessWidget {
  const _ReservationHeading();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 25,
              backgroundColor: Colors.white,
              foregroundColor: _accent,
              child: Icon(Icons.event_available_outlined),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TABEBUYA RESTAURANT',
                    style: TextStyle(
                      color: _accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                  Text(
                    'Buat reservasi',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: AppColors.textDark,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Pilih waktu, ruangan, dan menu untuk kunjunganmu.',
          style: TextStyle(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _RoomPhotoChoice extends StatelessWidget {
  const _RoomPhotoChoice({
    super.key,
    required this.name,
    required this.image,
    required this.description,
    required this.minimumSpend,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String? image;
  final String? description;
  final String? minimumSpend;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      enabled: onTap != null,
      button: true,
      child: Material(
        color: selected ? _selected : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
              color: selected ? _accent : _line, width: selected ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                SizedBox(
                  width: 72,
                  child: ReservationPhoto(image, radius: 9, aspectRatio: 1.5),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      if (description case final text? when text.isNotEmpty)
                        Text(text,
                            style: const TextStyle(
                                fontSize: 13, color: AppColors.textMuted)),
                      if (minimumSpend case final text?)
                        Text(text,
                            style: const TextStyle(
                                fontSize: 13,
                                color: _accent,
                                fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (selected)
                  const CircleAvatar(
                    radius: 10,
                    backgroundColor: _accent,
                    foregroundColor: Colors.white,
                    child: Icon(Icons.check, size: 14),
                  )
                else
                  const Icon(Icons.radio_button_unchecked,
                      size: 20, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
              color: AppColors.textDark, fontWeight: FontWeight.w700),
        ),
      );
}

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
    final radius = BorderRadius.circular(14);
    return TextField(
      controller: controller,
      readOnly: readOnly,
      onTap: onTap,
      minLines: 1,
      maxLines: readOnly ? 2 : 1,
      decoration: InputDecoration(
        hintText: hint,
        suffixIcon: suffix,
        filled: true,
        fillColor: _field,
        hintStyle: const TextStyle(color: AppColors.textMuted),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: _line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: _accent, width: 1.5),
        ),
      ),
    );
  }
}
