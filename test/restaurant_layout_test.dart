import 'package:reservasi_restaurant/widgets/reservation_photo.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:reservasi_restaurant/screens/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reservasi_restaurant/screens/admin/admin_main_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final width in [360.0, 1280.0]) {
    testWidgets('Navigasi pengelolaan pada lebar $width', (tester) async {
      SharedPreferences.setMockInitialValues({'user_nama': 'Admin'});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 880);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await http.runWithClient(() async {
        await tester.pumpWidget(const MaterialApp(home: AdminMainScreen()));
        await tester.pumpAndSettle();
        expect(find.text('Beranda restoran'), findsOneWidget);
        for (final entry in [
          ('Reservasi', 'Kelola reservasi'),
          ('Menu', 'Kelola menu'),
          ('Ruangan', 'Kelola ruangan'),
          ('Beranda', 'Beranda restoran')
        ]) {
          await tester.tap(find.text(entry.$1).last);
          await tester.pumpAndSettle();
          expect(find.text(entry.$2), findsOneWidget);
          if (entry.$1 == 'Reservasi') {
            expect(
                tester
                    .widget<ReservationPhoto>(find.byType(ReservationPhoto))
                    .filename,
                'vvip.png');
          }
          expect(tester.takeException(), isNull);
        }
        await tester.tap(find.text('Menu').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Ke beranda'));
        await tester.pumpAndSettle();
        expect(find.text('Beranda restoran'), findsOneWidget);
      },
          () => MockClient((req) async => http.Response(
              req.url.path == '/admin/stats'
                  ? '{}'
                  : req.url.path == '/reservations'
                      ? '[{"id":1,"nama_ruangan":"Salon","tanggal":"${DateTime.now().toIso8601String().split('T').first}","room_gambar":"vvip.png"}]'
                      : '[]',
              200)));
    });
  }
  testWidgets('Pelanggan memesan ruangan dari kartu katalog', (tester) async {
    await initializeDateFormatting('id_ID');
    SharedPreferences.setMockInitialValues({'user_nama': 'Tamu', 'user_id': 1});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 880);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: MainScreen()));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Pesan ruangan'));
      await tester.tap(find.text('Pesan ruangan'));
      await tester.pumpAndSettle();
      expect(find.text('Buat reservasi'), findsOneWidget);
      final selected = tester
          .widgetList<ChoiceChip>(find.byType(ChoiceChip))
          .where((chip) => chip.selected);
      expect(selected, hasLength(1));
      expect(
          tester
              .widget<ReservationPhoto>(find.descendant(
                  of: find.byWidget(selected.single),
                  matching: find.byType(ReservationPhoto)))
              .filename,
          'outdoor.png');
      await tester.tap(find.text('Riwayat').last);
      await tester.pumpAndSettle();
      expect(find.text('Riwayat reservasi'), findsOneWidget);
      await tester.tap(find.text('Beranda').last);
      await tester.pumpAndSettle();
      expect(find.text('Reservasi meja'), findsOneWidget);
      await tester.tap(find.text('Beranda').last);
      await tester.pumpAndSettle();
      expect(find.text('Pilih ruangan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
        () => MockClient((req) async => http.Response(
            req.url.path == '/rooms'
                ? '[{"id":7,"nama_ruangan":"Teras","kapasitas":4,"harga_per_jam":25000,"gambar":"outdoor.png"}]'
                : '[]',
            200)));
  });
}
