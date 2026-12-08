enum GuestGroup {
  one('1', 1),
  small('2–4', 2),
  medium('5–10', 5),
  large('Lebih dari 10', 11);

  const GuestGroup(this.label, this.minimum);
  final String label;
  final int minimum;
}

enum PaymentPlan {
  deposit('DP 50%'),
  full('Lunas');

  const PaymentPlan(this.label);
  final String label;

  int amountFor(int total) => this == deposit ? (total + 1) ~/ 2 : total;
}

abstract final class ReservationPolicy {
  static const vvipMinimum = 300000;
  static const vvipRooms = [1, 2];
  static const tableCount = 20;
  static const openingHour = 10;
  static const closingHour = 19;
  static final arrivalHours = List<int>.unmodifiable(
    List.generate(closingHour - openingHour, (index) => openingHour + index),
  );

  static String _roomName(String name) =>
      name.toLowerCase().replaceAll(RegExp('[^a-z]'), '');

  static bool isVvip(String name, {String? image}) =>
      _roomName('$name ${image ?? ''}').contains('vvip');

  static bool isOutdoor(String name, {String? image}) =>
      _roomName('$name ${image ?? ''}').contains('outdoor');

  static bool hasTableCodes(String name, {String? image}) {
    if (isVvip(name, image: image)) return false;
    final room = _roomName('$name ${image ?? ''}');
    return room.contains('indoor') || room.contains('outdoor');
  }

  static String tableCode(int table) => table.toString().padLeft(2, '0');

  static bool meetsMinimumSpend(String room, int menuTotal, {String? image}) =>
      !isVvip(room, image: image) || menuTotal >= vvipMinimum;

  static String formatHour(int hour) => '${hour.toString().padLeft(2, '0')}:00';

  static String endTimeFor(String arrival) =>
      formatHour(int.parse(arrival.split(':').first) + 1);
}
