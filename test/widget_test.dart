import 'package:flutter/material.dart';
import 'package:reservasi_restaurant/widgets/catalog_list.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reservasi_restaurant/main.dart';

void main() {
  testWidgets('Layar login tampil', (tester) async {
    await tester.pumpWidget(const ReservasiApp());
    await tester.pumpAndSettle();
    expect(find.text('tabebuya'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
  testWidgets('Katalog kosong dapat dimuat ulang dari sumber data',
      (tester) async {
    var rows = <Map<String, dynamic>>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CatalogList(
      load: () async => rows,
      empty: 'Belum ada ruangan',
      builder: (data) => Text(data.first['nama_ruangan'] as String),
    ))));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada ruangan'), findsOneWidget);
    rows = [
      {'nama_ruangan': 'Teras'}
    ];
    await tester.tap(find.text('Muat ulang'));
    await tester.pumpAndSettle();
    expect(find.text('Teras'), findsOneWidget);
  });
}
