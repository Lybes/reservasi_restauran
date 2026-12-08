// ignore_for_file: depend_on_referenced_packages
// FlutterFire platform interfaces let widget tests exercise the real app queries.
import 'dart:io';

import 'package:cloud_firestore_platform_interface/cloud_firestore_platform_interface.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:reservasi_restaurant/data/cart_store.dart';
import 'package:reservasi_restaurant/models/menu_item.dart';
import 'package:reservasi_restaurant/models/reservation_policy.dart';
import 'package:reservasi_restaurant/screens/admin/admin_main_screen.dart';
import 'package:reservasi_restaurant/screens/admin/admin_menu_screen.dart';
import 'package:reservasi_restaurant/screens/menu_list_screen.dart';
import 'package:reservasi_restaurant/screens/main_screen.dart';
import 'package:reservasi_restaurant/screens/reservasi_screen.dart';
import 'package:reservasi_restaurant/services/api_service.dart';
import 'package:reservasi_restaurant/widgets/reservation_photo.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final firestore = _TestFirestore();
  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    FirebaseAuthPlatform.instance = _TestAuth();
    FirebaseFirestorePlatform.instance = firestore;
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    firestore.rows.clear();
  });

  for (final width in [360.0, 1280.0]) {
    testWidgets('Navigasi pengelolaan pada lebar $width', (tester) async {
      firestore.rows.addAll({
        'users/test-user': {'nama': 'Admin', 'role': 'admin'},
        'reservations/future-reservation': {
          'nama_ruangan': 'Indoor',
          'tanggal': '2099-01-01',
          'room_gambar': 'indoor.png',
          'kode_meja': '12',
          'status': 'Menunggu Verifikasi',
          'bukti_bayar': 'https://example.com/proof.jpg',
          'jenis_pembayaran': 'DP 50%',
          'jumlah_dibayar': 75000,
        },
        'menu/1': {
          'id': 1,
          'nama': 'Nasi Goreng',
          'harga': 25000,
          'kategori': 'makanan'
        },
        'menu/2': {
          'id': 2,
          'nama': 'Es Teh',
          'harga': 10000,
          'kategori': 'minuman'
        },
        'rooms/3': {
          'id': 3,
          'nama_ruangan': 'VVIP',
          'gambar': 'vvip.png',
          'kapasitas': 20
        },
      });
      _setViewport(tester, width);
      await tester.pumpWidget(const MaterialApp(home: AdminMainScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Ringkasan Aktivitas'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('ADMIN'), findsOneWidget);
      for (final entry in [
        ('Kelola Reservasi', 'Kelola Reservasi'),
        ('Kelola Menu', 'Daftar Menu Restoran'),
        ('Kelola Ruangan', 'Kelola Ruangan & Meja'),
        ('Beranda', 'Ringkasan Aktivitas'),
      ]) {
        await tester.tap(find.widgetWithText(NavigationDestination, entry.$1));
        await tester.pumpAndSettle();
        expect(find.text(entry.$2), findsWidgets);
        if (entry.$1 == 'Kelola Reservasi') {
          expect(find.text('Semua tanggal'), findsOneWidget);
          expect(find.text('Meja 12'), findsOneWidget);
          expect(find.text('Lihat foto bukti pembayaran'), findsOneWidget);
          expect(find.text('Terima bukti'), findsOneWidget);
        }
        if (entry.$1 == 'Kelola Menu') {
          expect(find.text('Nasi Goreng'), findsOneWidget);
          await tester.tap(find.text('Minuman'));
          await tester.pumpAndSettle();
          expect(find.text('Es Teh'), findsOneWidget);
          expect(find.text('Nasi Goreng'), findsNothing);
        }
        if (entry.$1 == 'Kelola Ruangan') {
          expect(find.textContaining('Ruang 1 dan 2'), findsOneWidget);
          expect(
              find.textContaining('Minimum belanja Rp300.000'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      }
      await tester
          .tap(find.widgetWithText(NavigationDestination, 'Kelola Menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ke beranda'));
      await tester.pumpAndSettle();
      expect(find.text('Ringkasan Aktivitas'), findsOneWidget);
    });
  }

  testWidgets('Pelanggan memesan ruangan dari kartu katalog', (tester) async {
    firestore.rows.addAll({
      'users/test-user': {'nama': 'Tamu', 'role': 'pelanggan'},
      'rooms/7': {
        'id': 7,
        'nama_ruangan': 'Teras',
        'kapasitas': 20,
        'harga_per_jam': 25000,
        'gambar': 'outdoor.png',
      },
    });
    _setViewport(tester, 360);
    await tester.pumpWidget(const MaterialApp(home: MainScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Pesan ruangan'), 200);
    await tester.tap(find.text('Pesan ruangan'));
    await tester.pumpAndSettle();
    expect(find.text('Buat reservasi'), findsOneWidget);
    final outdoor = find.byKey(const ValueKey('pilih-ruangan-7'));
    expect(find.descendant(of: outdoor, matching: find.text('Udara terbuka')),
        findsOneWidget);
    expect(find.descendant(of: outdoor, matching: find.byIcon(Icons.check)),
        findsOneWidget);
    expect(
        tester
            .widget<ReservationPhoto>(find.descendant(
              of: outdoor,
              matching: find.byType(ReservationPhoto),
            ))
            .filename,
        'outdoor.png');
    expect(find.text('Pilih Nomor Meja*'), findsOneWidget);
    expect(find.text('01'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
    await tester.tap(find.text('Riwayat').last);
    await tester.pumpAndSettle();
    expect(find.text('Riwayat reservasi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin memilih file foto dan pelanggan melihat foto tersimpan',
      (tester) async {
    final bytes = (await tester
        .runAsync(() => File('assets/images/logoresto.png').readAsBytes()))!;
    final originalPicker = ImagePickerPlatform.instance;
    final picker = _TestImagePicker(
        XFile.fromData(bytes, path: 'foto-menu.png', name: 'foto-menu.png'));
    ImagePickerPlatform.instance = picker;
    addTearDown(() => ImagePickerPlatform.instance = originalPicker);

    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: AdminMenuScreen())));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tambah Menu'));
    await tester.pumpAndSettle();
    final fields = find.descendant(
        of: find.byType(AlertDialog), matching: find.byType(TextField));
    await tester.enterText(fields.at(0), 'Menu Foto');
    await tester.enterText(fields.at(1), '25000');
    await tester.ensureVisible(find.text('Pilih File Foto'));
    await tester.runAsync(() async {
      await tester.tap(find.text('Pilih File Foto'));
      final filename = find.text('foto-menu.png');
      for (var attempt = 0;
          attempt < 100 && filename.evaluate().isEmpty;
          attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    expect(picker.source, ImageSource.gallery);
    expect(find.text('foto-menu.png'), findsOneWidget);
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();

    final item = firestore.rows['menu/1']!;
    expect(MenuItem.photoFrom(item), bytes);
    expect(item['gambar'], isEmpty);
    expect(
        await ApiService.updateMenu(
            id: 1, nama: 'Menu Foto', kategori: 'makanan', harga: 26000),
        isTrue);
    expect(MenuItem.photoFrom(item), bytes);

    await tester.pumpWidget(const MaterialApp(
        key: ValueKey('katalog-foto'), home: MenuListScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Menu Foto'), findsOneWidget);
    final photos =
        tester.widgetList<ReservationPhoto>(find.byType(ReservationPhoto));
    expect(photos.single.bytes, bytes);
  });

  for (final width in [360.0, 1280.0]) {
    testWidgets('Foto VVIP mengikuti total menu pada lebar $width',
        (tester) async {
      firestore.rows['rooms/8'] = {
        'id': 8,
        'nama_ruangan': 'VVIP',
        'kapasitas': 20,
        'gambar': 'vvip.png',
      };
      final selected = ValueNotifier<int?>(8);
      addTearDown(selected.dispose);
      final cart = CartStore.instance;
      addTearDown(cart.clear);
      const menu = MenuItem(9, 'Menu uji', 'Rp150.000', '');
      _setViewport(tester, width);
      await tester.pumpWidget(
          MaterialApp(home: ReservasiScreen(selectedRoom: selected)));
      await tester.pumpAndSettle();

      final photo = find.byKey(const ValueKey('pilih-ruangan-8'));
      final button = find.descendant(of: photo, matching: find.byType(InkWell));
      expect(selected.value, isNull);
      expect(
          find.descendant(of: photo, matching: find.byType(ReservationPhoto)),
          findsOneWidget);
      expect(tester.widget<InkWell>(button).onTap, isNull);
      expect(find.text('Privat & eksklusif'), findsOneWidget);
      expect(find.text('Min. spend Rp300.000'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsNothing);
      expect(find.text('Ruang 1'), findsNothing);

      cart.addItem(menu);
      await tester.pumpAndSettle();
      expect(tester.widget<InkWell>(button).onTap, isNull);
      cart.addItem(menu);
      await tester.pumpAndSettle();
      await tester.ensureVisible(photo);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(selected.value, 8);
      final roomTwo = find.widgetWithText(ChoiceChip, 'Ruang 2');
      expect(find.widgetWithText(ChoiceChip, 'Ruang 1'), findsOneWidget);
      await tester.ensureVisible(roomTwo);
      await tester.tap(roomTwo);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(roomTwo).selected, isTrue);

      cart.decreaseItem(menu);
      await tester.pumpAndSettle();
      expect(selected.value, isNull);
      expect(tester.widget<InkWell>(button).onTap, isNull);
      expect(roomTwo, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  test('Nomor ruang VVIP divalidasi dan disimpan bersama reservasi', () async {
    firestore.rows.addAll({
      'users/test-user': {'nama': 'Tamu'},
      'rooms/8': {'nama_ruangan': 'VVIP', 'kapasitas': 20},
      'menu/9': {'nama': 'Menu uji', 'harga': 150000},
    });
    Future<void> submit(int? number, {required bool expected}) async {
      final saved = await ApiService.createReservation(
        customerName: 'Tamu',
        roomId: 8,
        tanggal: DateTime.now()
            .add(const Duration(days: 3))
            .toIso8601String()
            .split('T')
            .first,
        waktu: '12:00',
        guests: GuestGroup.small,
        vvipRoom: number,
        items: [
          {'menu_item_id': 9, 'jumlah': 2}
        ],
      );
      if (expected) {
        expect(saved?.namaRuanganLengkap, 'VVIP · Ruang $number');
      } else {
        expect(saved, isNull);
      }
    }

    await submit(null, expected: false);
    await submit(3, expected: false);
    await submit(2, expected: true);
    expect(firestore.rows['reservations/generated']?['nomor_ruang_vvip'], 2);
  });
}

void _setViewport(WidgetTester tester, double width) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 880);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _TestAuth extends FirebaseAuthPlatform {
  @override
  FirebaseAuthPlatform delegateFor({required FirebaseApp app}) => this;

  @override
  FirebaseAuthPlatform setInitialValues({
    InternalUserDetails? currentUser,
    String? languageCode,
  }) =>
      this;

  @override
  UserPlatform get currentUser => _TestUser(
        this,
        _TestMultiFactor(this),
        InternalUserDetails(
          userInfo: InternalUserInfo(
            uid: 'test-user',
            isAnonymous: false,
            isEmailVerified: true,
          ),
          providerData: [],
        ),
      );
}

class _TestUser extends UserPlatform {
  _TestUser(super.auth, super.multiFactor, super.user);
}

class _TestImagePicker extends ImagePickerPlatform {
  _TestImagePicker(this.file);

  final XFile file;
  ImageSource? source;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    this.source = source;
    return file;
  }
}

class _TestMultiFactor extends MultiFactorPlatform {
  _TestMultiFactor(super.auth);
}

class _TestFirestore extends FirebaseFirestorePlatform {
  final rows = <String, Map<String, dynamic>>{};
  static final metadata = InternalSnapshotMetadata(
    hasPendingWrites: false,
    isFromCache: false,
  );

  @override
  FirebaseFirestorePlatform delegateFor({
    required FirebaseApp app,
    required String databaseId,
  }) =>
      this;

  @override
  CollectionReferencePlatform collection(String collectionPath) =>
      _TestCollection(this, collectionPath);

  @override
  DocumentReferencePlatform doc(String documentPath) =>
      _TestDocument(this, documentPath);
}

class _TestCollection extends CollectionReferencePlatform {
  _TestCollection(this.backend, String path) : super(backend, path) {
    parameters
        .addAll({'orderBy': <List<dynamic>>[], 'where': <List<dynamic>>[]});
  }

  final _TestFirestore backend;

  @override
  QueryPlatform orderBy(Iterable<List<dynamic>> orders) => this;

  @override
  QueryPlatform limit(int limit) => this;

  @override
  QueryPlatform where(List<List<dynamic>> conditions) => this;

  @override
  DocumentReferencePlatform doc([String? id]) =>
      backend.doc('$path/${id ?? 'generated'}');

  @override
  Future<QuerySnapshotPlatform> get(
      [GetOptions options = const GetOptions()]) async {
    final docs = backend.rows.entries
        .where((row) => row.key.startsWith('$path/'))
        .map((row) => DocumentSnapshotPlatform(
              backend,
              row.key,
              row.value,
              _TestFirestore.metadata,
            ))
        .toList();
    return QuerySnapshotPlatform(
        docs, [], SnapshotMetadataPlatform(false, false));
  }
}

class _TestDocument extends DocumentReferencePlatform {
  _TestDocument(this.backend, String path) : super(backend, path);

  final _TestFirestore backend;

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    backend.rows[path] = data;
  }

  @override
  Future<void> update(Map<FieldPath, dynamic> data) async {
    backend.rows[path]!.addEntries(data.entries
        .map((entry) => MapEntry(entry.key.components.single, entry.value)));
  }

  @override
  Future<DocumentSnapshotPlatform> get(
          [GetOptions options = const GetOptions()]) async =>
      DocumentSnapshotPlatform(
        backend,
        path,
        backend.rows[path],
        _TestFirestore.metadata,
      );
}
