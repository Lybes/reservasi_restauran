import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/reservasi_data.dart';
import '../models/reservation_policy.dart';

class AuthResult {
  final bool success;
  final String message;
  final String? role;
  const AuthResult(this.success, this.message, {this.role});
}

class ApiService {
  // Web / Windows / macOS / Linux : http://localhost:3000
  // Emulator Android              : http://10.0.2.2:3000
  // HP fisik                      : ganti ke http://IP_LAPTOP:3000
  static String get baseUrl {
    if (kIsWeb) return 'http://localhost:3000';
    try {
      if (Platform.isAndroid) return 'http://10.0.2.2:3000';
    } catch (_) {}
    return 'http://localhost:3000';
  }

  static const _headers = {'Content-Type': 'application/json'};

  // ---------- AUTH ----------
  static Future<AuthResult> login(String email, String password) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/login'),
            headers: _headers,
            body: jsonEncode({'email': email.trim(), 'password': password}),
          )
          .timeout(const Duration(seconds: 10));

      final body = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 200) {
        final role = (body['role'] ?? 'pelanggan').toString();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('user_id', body['id'] as int);
        await prefs.setString('user_nama', body['nama'] as String);
        await prefs.setString('user_email', body['email'] as String);
        await prefs.setString('user_role', role);
        return AuthResult(true, 'Login berhasil.', role: role);
      }
      return AuthResult(false, (body['message'] ?? 'Login gagal.').toString());
    } on SocketException {
      return const AuthResult(false, 'Tidak bisa terhubung ke server.');
    } on http.ClientException {
      return const AuthResult(false, 'Tidak bisa terhubung ke server.');
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');
      return const AuthResult(false, 'Terjadi kesalahan. Coba lagi.');
    }
  }

  static Future<AuthResult> register(
    String nama,
    String email,
    String password, {
    String role = 'pelanggan',
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/register'),
            headers: _headers,
            body: jsonEncode({
              'nama': nama.trim(),
              'email': email.trim(),
              'password': password,
              'role': role,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 201) {
        return const AuthResult(true, 'Registrasi berhasil. Silakan masuk.');
      }
      return AuthResult(
          false, (body['message'] ?? 'Registrasi gagal.').toString());
    } on SocketException {
      return const AuthResult(false, 'Tidak bisa terhubung ke server.');
    } on http.ClientException {
      return const AuthResult(false, 'Tidak bisa terhubung ke server.');
    } catch (e) {
      debugPrint('REGISTER ERROR: $e');
      return const AuthResult(false, 'Terjadi kesalahan. Coba lagi.');
    }
  }

  static Future<int?> currentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('user_id');
  }

  static Future<String?> currentUserNama() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final profile = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        return profile.data()?['nama']?.toString();
      }
    } catch (e) {
      debugPrint('FETCH USER NAME ERROR: $e');
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_nama');
  }

  static Future<String?> currentUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_email');
  }

  static Future<String?> currentUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_role');
  }

  static Future<bool> isAdmin() async {
    final role = await currentUserRole();
    return role == 'admin';
  }

  static Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // ---------- STATS (ADMIN) ----------
  static Map<String, dynamic> adminStats(
    List<Map<String, dynamic>> reservations,
  ) {
    var pending = 0;
    var confirmed = 0;
    num paid = 0;
    for (final reservation in reservations) {
      final status = reservation['status'];
      if (status == 'Menunggu Konfirmasi' || status == 'Menunggu Verifikasi') {
        pending++;
      }
      if (status == 'Berhasil' || status == 'Selesai') {
        confirmed++;
        paid += num.tryParse(reservation['jumlah_dibayar'].toString()) ??
            num.tryParse(reservation['total_harga'].toString()) ??
            0;
      }
    }
    return {
      'total_reservations': reservations.length,
      'pending_reservations': pending,
      'confirmed_reservations': confirmed,
      'total_revenue': paid,
    };
  }

  // ---------- RESERVATIONS ----------
  static Future<List<Map<String, dynamic>>> fetchReservations({
    int? userId,
    String? status,
    bool reportError = false,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        if (reportError) throw StateError('Sesi telah berakhir');
        return [];
      }

      final db = FirebaseFirestore.instance;

      final userDoc = await db.collection('users').doc(user.uid).get();

      final role = userDoc.data()?['role'];

      Query<Map<String, dynamic>> query = db.collection('reservations');

      if (role != 'admin') {
        query = query.where(
          'user_id',
          isEqualTo: user.uid,
        );
      }

      final snapshot = await query.get();

      final reservations = snapshot.docs.map((doc) {
        return {
          ...doc.data(),
          'id': doc.id,
        };
      }).toList();

      if (status != null && status != 'Semua') {
        reservations.removeWhere(
          (data) => data['status'] != status,
        );
      }

      reservations.sort((a, b) => (b['tanggal'] ?? '').toString().compareTo(
            (a['tanggal'] ?? '').toString(),
          ));

      debugPrint('TOTAL RESERVASI: ${reservations.length}');

      return reservations;
    } catch (e) {
      debugPrint('FETCH RESERVATIONS FIREBASE ERROR: $e');
      if (reportError) rethrow;
      return [];
    }
  }

  static Future<ReservasiData?> createReservation({
    required String customerName,
    required int roomId,
    required String tanggal,
    required String waktu,
    required GuestGroup guests,
    int? table,
    int? vvipRoom,
    String catatan = '',
    List<Map<String, dynamic>> items = const [],
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || customerName.trim().isEmpty) return null;

      final db = FirebaseFirestore.instance;
      final userData =
          (await db.collection('users').doc(user.uid).get()).data();
      final roomData =
          (await db.collection('rooms').doc(roomId.toString()).get()).data();
      if (userData == null || roomData == null) return null;

      final roomName = roomData['nama_ruangan']?.toString() ?? '';
      final roomImage = roomData['gambar']?.toString();
      final isVvip = ReservationPolicy.isVvip(roomName, image: roomImage);
      if (isVvip && !ReservationPolicy.vvipRooms.contains(vvipRoom)) {
        return null;
      }
      final capacity = int.tryParse(roomData['kapasitas'].toString());
      if (capacity != null && guests.minimum > capacity) return null;
      final needsTable =
          ReservationPolicy.hasTableCodes(roomName, image: roomImage);
      if (needsTable &&
          (table == null ||
              table < 1 ||
              table > ReservationPolicy.tableCount)) {
        return null;
      }

      if (!isFutureArrival(tanggal, waktu) ||
          !ReservationPolicy.arrivalHours
              .map(ReservationPolicy.formatHour)
              .contains(waktu)) {
        return null;
      }
      final jamSelesai = ReservationPolicy.endTimeFor(waktu);

      final detailItems = await Future.wait(items.map((item) async {
        final menu = await db
            .collection('menu')
            .doc(item['menu_item_id'].toString())
            .get();
        final data = menu.data();
        final qty = int.tryParse(item['jumlah'].toString());
        final price = num.tryParse(data?['harga'].toString() ?? '')?.toInt();
        if (data == null ||
            qty == null ||
            qty <= 0 ||
            price == null ||
            price < 0) {
          throw StateError('Item menu tidak valid');
        }
        return <String, dynamic>{
          'menu_item_id': item['menu_item_id'],
          'nama': data['nama'],
          'kategori': data['kategori'],
          'harga': price,
          'jumlah': qty,
          'subtotal': price * qty,
          'gambar': data['gambar'],
        };
      }));
      final menuTotal = detailItems.fold<int>(
          0, (total, item) => total + (item['subtotal'] as int));
      if (!ReservationPolicy.meetsMinimumSpend(roomName, menuTotal,
          image: roomImage)) {
        return null;
      }
      final reservation = db.collection('reservations').doc();
      final data = <String, dynamic>{
        'id': reservation.id,
        'user_id': user.uid,
        'room_id': roomId,
        'customer_name': customerName,
        'tanggal': tanggal,
        'jam_mulai': waktu,
        'jam_selesai': jamSelesai,
        'jumlah_orang': guests.minimum,
        'kategori_jumlah_orang': guests.label,
        if (needsTable && table != null)
          'kode_meja': ReservationPolicy.tableCode(table),
        if (isVvip) 'nomor_ruang_vvip': vvipRoom,
        'catatan': catatan,
        'total_harga': menuTotal,
        'status': menuTotal > 0 ? 'Menunggu Pembayaran' : 'Menunggu Konfirmasi',
        'nama_ruangan': roomName,
        'room_gambar': roomImage,
        'user_nama': userData['nama'],
        'user_email': user.email,
        'items': detailItems,
        'createdAt': FieldValue.serverTimestamp(),
      };
      await reservation.set(data);
      return ReservasiData.fromJson(data);
    } catch (e) {
      debugPrint('CREATE RESERVATION FIREBASE ERROR: $e');
      return null;
    }
  }

  static bool isFutureArrival(String date, String time) {
    final arrival = DateTime.tryParse('${date}T$time:00+07:00');
    return arrival != null && arrival.isAfter(DateTime.now());
  }

  static Future<bool> updateReservationStatus(
    String id,
    String status, {
    required String expectedStatus,
  }) async {
    try {
      final db = FirebaseFirestore.instance;
      final ref = db.collection('reservations').doc(id);
      return await db.runTransaction((transaction) async {
        final reservation = (await transaction.get(ref)).data();
        if (reservation == null || reservation['status'] != expectedStatus) {
          return false;
        }
        if (status == 'Berhasil' &&
            expectedStatus == 'Menunggu Verifikasi' &&
            reservation['bukti_bayar_foto'] == null &&
            (reservation['bukti_bayar']?.toString().isEmpty ?? true)) {
          return false;
        }

        transaction.update(ref, {
          'status': status,
          if (expectedStatus == 'Menunggu Verifikasi' &&
              status == 'Menunggu Pembayaran') ...{
            'bukti_bayar_foto': FieldValue.delete(),
            'bukti_bayar': FieldValue.delete(),
            'metode_pembayaran': FieldValue.delete(),
            'jenis_pembayaran': FieldValue.delete(),
            'jumlah_dibayar': FieldValue.delete(),
            'bukti_dikirim_pada': FieldValue.delete(),
          },
        });
        return true;
      });
    } catch (e) {
      debugPrint('UPDATE STATUS FIREBASE ERROR: $e');
      return false;
    }
  }

  static Future<bool> deleteReservation(String id) async {
    try {
      await FirebaseFirestore.instance
          .collection('reservations')
          .doc(id)
          .delete();

      debugPrint('RESERVASI BERHASIL DIHAPUS: $id');
      return true;
    } catch (e) {
      debugPrint('DELETE RESERVATION ERROR: $e');
      return false;
    }
  }

  // ---------- BUKTI BAYAR ----------
  static const maxProofBytes = 700 * 1024;

  static Future<({bool success, String message})> uploadBuktiBayar({
    required String reservationId,
    required PaymentPlan payment,
    required Uint8List photo,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || photo.isEmpty || photo.length > maxProofBytes) {
      return (
        success: false,
        message: 'Gunakan foto bukti bayar maksimal 700 KB.'
      );
    }

    try {
      final db = FirebaseFirestore.instance;
      final ref = db.collection('reservations').doc(reservationId);
      final saved = await db.runTransaction((transaction) async {
        final current = (await transaction.get(ref)).data();
        final total = int.tryParse(current?['total_harga'].toString() ?? '');
        final deadline = switch (current?['batas_bayar']) {
          final Timestamp value => value.toDate(),
          final String value => DateTime.tryParse(value),
          _ => null,
        };
        if (current?['user_id'] != user.uid ||
            current?['status'] != 'Menunggu Pembayaran' ||
            total == null ||
            total <= 0 ||
            (deadline != null && !deadline.isAfter(DateTime.now()))) {
          return false;
        }

        transaction.update(ref, {
          'bukti_bayar_foto': Blob(photo),
          'metode_pembayaran': 'QRIS',
          'jenis_pembayaran': payment.label,
          'jumlah_dibayar': payment.amountFor(total),
          'status': 'Menunggu Verifikasi',
          'bukti_dikirim_pada': FieldValue.serverTimestamp(),
        });
        return true;
      });
      if (saved) return (success: true, message: 'Bukti pembayaran terkirim.');
      return (
        success: false,
        message: 'Reservasi ini tidak menunggu pembayaran.'
      );
    } catch (e) {
      debugPrint('UPLOAD BUKTI ERROR: $e');
      return (success: false, message: 'Gagal mengunggah bukti. Coba lagi.');
    }
  }

  /// URL publik untuk menampilkan gambar bukti bayar.
  /// [namaFile] bisa berupa nama file saja, atau path lengkap dari DB.
  static String buktiUrl(String namaFile) {
    if (namaFile.startsWith('http://') || namaFile.startsWith('https://')) {
      return namaFile; // sudah URL lengkap
    }
    // Sesuaikan folder dengan backend-mu (mis. /uploads/bukti/)
    final bersih = namaFile.startsWith('/') ? namaFile.substring(1) : namaFile;
    return bersih.startsWith('uploads/bukti/')
        ? '$baseUrl/$bersih'
        : '$baseUrl/uploads/bukti/$bersih';
  }

  // ---------- ROOMS ----------
  static Future<List<Map<String, dynamic>>> fetchRooms(
      {bool reportError = false}) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('rooms')
          .orderBy('id')
          .get();

      final rooms = snapshot.docs.map((doc) => doc.data()).toList();

      final guestLabel = RegExp(
        r'\b(orang|tamu)\b',
        caseSensitive: false,
      );

      for (final room in rooms) {
        final description = room['deskripsi'];

        if (description is String) {
          room['deskripsi'] = description.replaceAll(guestLabel, 'pelanggan');
        }
      }

      return rooms;
    } catch (e) {
      debugPrint('FETCH ROOMS FIREBASE ERROR: $e');
    }

    if (reportError) {
      throw Exception('Gagal memuat katalog');
    }

    return [];
  }

  static Future<bool> addRoom({
    required String nama,
    required int kapasitas,
    required String deskripsi,
    String? gambar,
  }) async {
    try {
      final db = FirebaseFirestore.instance;

      final snapshot = await db
          .collection('rooms')
          .orderBy('id', descending: true)
          .limit(1)
          .get();

      final int newId = snapshot.docs.isEmpty
          ? 1
          : (snapshot.docs.first.data()['id'] as num).toInt() + 1;

      await db.collection('rooms').doc(newId.toString()).set({
        'id': newId,
        'nama_ruangan': nama,
        'kapasitas': kapasitas,
        'deskripsi': deskripsi,
        'gambar': gambar ?? '',
      });

      debugPrint('RUANGAN BERHASIL DITAMBAHKAN');
      return true;
    } catch (e) {
      debugPrint('ADD ROOM FIREBASE ERROR: $e');
      return false;
    }
  }

  static Future<bool> updateRoom({
    required int id,
    required String nama,
    required int kapasitas,
    required String deskripsi,
    String? gambar,
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(id.toString())
          .update({
        'nama_ruangan': nama,
        'kapasitas': kapasitas,
        'deskripsi': deskripsi,
        if (gambar != null) 'gambar': gambar,
      });

      debugPrint('RUANGAN BERHASIL DIPERBARUI');
      return true;
    } catch (e) {
      debugPrint('UPDATE ROOM FIREBASE ERROR: $e');
      return false;
    }
  }

  static Future<bool> deleteRoom(int id) async {
    try {
      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(id.toString())
          .delete();

      debugPrint('RUANGAN BERHASIL DIHAPUS');
      return true;
    } catch (e) {
      debugPrint('DELETE ROOM FIREBASE ERROR: $e');
      return false;
    }
  }

  // ---------- MENU ----------
  static const maxMenuPhotoBytes = 700 * 1024;

  static Future<List<Map<String, dynamic>>> fetchMenu(
      {String? kategori, bool reportError = false}) async {
    try {
      Query<Map<String, dynamic>> query =
          FirebaseFirestore.instance.collection('menu');

      if (kategori != null && kategori.isNotEmpty) {
        query = query.where('kategori', isEqualTo: kategori);
      }

      final snapshot = await query.get();

      final menus = snapshot.docs.map((doc) => doc.data()).toList();

      menus.sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));

      return menus;
    } catch (e) {
      debugPrint('FETCH MENU ERROR: $e');
    }

    if (reportError) throw Exception('Gagal memuat katalog');
    return [];
  }

  static Future<bool> addMenu({
    required String nama,
    required String kategori,
    required int harga,
    String? gambar,
    Uint8List? foto,
  }) async {
    if (foto != null && (foto.isEmpty || foto.length > maxMenuPhotoBytes)) {
      return false;
    }
    try {
      final db = FirebaseFirestore.instance;

      final snapshot = await db
          .collection('menu')
          .orderBy('id', descending: true)
          .limit(1)
          .get();

      final int newId = snapshot.docs.isEmpty
          ? 1
          : (snapshot.docs.first.data()['id'] as num).toInt() + 1;

      await db.collection('menu').doc(newId.toString()).set({
        'id': newId,
        'nama': nama,
        'kategori': kategori,
        'harga': harga,
        'gambar': gambar ?? '',
        if (foto != null) 'gambar_foto': Blob(foto),
      });

      debugPrint('MENU BERHASIL DITAMBAHKAN');
      return true;
    } catch (e) {
      debugPrint('ADD MENU FIREBASE ERROR: $e');
      return false;
    }
  }

  static Future<bool> updateMenu({
    required int id,
    required String nama,
    required String kategori,
    required int harga,
    String? gambar,
    Uint8List? foto,
  }) async {
    if (foto != null && (foto.isEmpty || foto.length > maxMenuPhotoBytes)) {
      return false;
    }
    try {
      await FirebaseFirestore.instance
          .collection('menu')
          .doc(id.toString())
          .update({
        'nama': nama,
        'kategori': kategori,
        'harga': harga,
        if (gambar != null) 'gambar': gambar,
        if (foto != null) 'gambar_foto': Blob(foto),
      });

      debugPrint('MENU BERHASIL DIPERBARUI');
      return true;
    } catch (e) {
      debugPrint('UPDATE MENU FIREBASE ERROR: $e');
      return false;
    }
  }

  static Future<bool> deleteMenu(int id) async {
    try {
      await FirebaseFirestore.instance
          .collection('menu')
          .doc(id.toString())
          .delete();

      debugPrint('MENU BERHASIL DIHAPUS');
      return true;
    } catch (e) {
      debugPrint('DELETE MENU FIREBASE ERROR: $e');
      return false;
    }
  }
}
