import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:reservasi_restaurant/models/reservasi_data.dart';
import 'package:reservasi_restaurant/models/reservation_policy.dart';
import 'package:reservasi_restaurant/screens/pembayaran_screen.dart';
import 'package:reservasi_restaurant/screens/reservasi_screen.dart';
import 'package:reservasi_restaurant/services/api_service.dart';

void main() {
  test('Kode meja, grup pelanggan, dan minimum belanja VVIP', () {
    expect(ReservationPolicy.hasTableCodes('Indoor'), isTrue);
    expect(
        ReservationPolicy.hasTableCodes('Teras', image: 'outdoor.png'), isTrue);
    expect(ReservationPolicy.hasTableCodes('VVIP'), isFalse);
    expect(ReservationPolicy.tableCode(1), '01');
    expect(ReservationPolicy.tableCode(20), '20');
    expect(GuestGroup.values.map((group) => group.minimum), [1, 2, 5, 11]);
    expect(ReservationPolicy.meetsMinimumSpend('Outdoor', 0), isTrue);
    expect(ReservationPolicy.meetsMinimumSpend('VVIP', 299999), isFalse);
    expect(ReservationPolicy.meetsMinimumSpend('VVIP', 300000), isTrue);
    expect(ReservationPolicy.meetsMinimumSpend('VVIP', 400000), isTrue);
    expect(PaymentPlan.deposit.amountFor(150001), 75001);
    expect(ReservationPolicy.arrivalHours.first, 10);
    expect(ReservationPolicy.arrivalHours.last, 18);
    expect(ReservationPolicy.endTimeFor('18:00'), '19:00');
  });

  test('Foto bukti dan jumlah DP tampil tanpa menggandakan pendapatan', () {
    final photos = Uint8List.fromList([1, 2, 3]);
    final row = {
      'kode_meja': '04',
      'jumlah_orang': 5,
      'kategori_jumlah_orang': '5–10',
      'bukti_bayar_foto': Blob(photos),
      'jenis_pembayaran': 'DP 50%',
      'jumlah_dibayar': 150000,
      'total_harga': 300000,
      'status': 'Berhasil',
    };
    final reservation = ReservasiData.fromJson(row);
    expect(reservation.fotoBuktiBayar, photos);
    expect(reservation.kodeMeja, '04');
    expect(reservation.jumlahOrang, '5–10 pelanggan');
    expect(reservation.jumlahDibayar, 150000);
    final stats = ApiService.adminStats([
      row,
      {...row, 'status': 'Menunggu Verifikasi'},
      {'total_harga': 60000, 'status': 'Selesai'},
    ]);
    expect(stats['pending_reservations'], 1);
    expect(stats['confirmed_reservations'], 2);
    expect(stats['total_revenue'], 210000);
  });

  for (final width in [360.0, 1000.0]) {
    testWidgets('Dialog jam 24 jam dan konfirmasi jadwal pada lebar $width',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await initializeDateFormatting('id_ID');
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final room = ValueNotifier<int?>(null);
      addTearDown(room.dispose);
      await tester
          .pumpWidget(MaterialApp(home: ReservasiScreen(selectedRoom: room)));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15').last);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      final picker = find.byType(TimePickerDialog);
      expect(find.text('JAM MULAI'), findsOneWidget);
      expect(tester.widget<TimePickerDialog>(picker).orientation,
          width >= 680 ? Orientation.landscape : Orientation.portrait);
      expect(
          MediaQuery.of(tester.element(picker)).alwaysUse24HourFormat, isTrue);

      if (width >= 680) {
        await tester.tap(find.byIcon(Icons.keyboard_outlined));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).last, '30');
        await tester.tap(find.text('OKE'));
        await tester.pumpAndSettle();
        expect(find.textContaining('dengan menit 00'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.keyboard_outlined));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).last, '00');
      }
      await tester.tap(find.text('OKE'));
      await tester.pumpAndSettle();
      expect(picker, findsNothing);
      final field = tester.widget<TextField>(find.byType(TextField).first);
      expect(field.controller?.text, endsWith('· 10:00 - 11:00'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Pilihan DP menghitung tagihan dan QRIS memiliki pesan cadangan',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: PembayaranScreen(
          reservasi: ReservasiData.fromJson({
        'nama_ruangan': 'VVIP',
        'total_harga': 300000,
        'status': 'Menunggu Pembayaran',
      })),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DP 50%'));
    await tester.pumpAndSettle();
    expect(find.textContaining('150.000'), findsNWidgets(2));
    expect(find.text('Bayar dengan QRIS'), findsOneWidget);
    expect(find.text('QRIS DEMO'), findsOneWidget);
  });
}
