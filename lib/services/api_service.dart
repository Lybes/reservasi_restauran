import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // ---------- STATS (ADMIN) ----------
 static Future<Map<String, dynamic>?> fetchAdminStats() async {
  try {
    final snapshot = await FirebaseFirestore.instance
        .collection('reservations')
        .get();

    int totalReservations = snapshot.docs.length;
    int pendingReservations = 0;
    int confirmedReservations = 0;
    num totalRevenue = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final status = data['status']?.toString() ?? '';

      final harga =
          num.tryParse(data['total_harga'].toString()) ?? 0;

      if (status == 'Menunggu Konfirmasi') {
        pendingReservations++;
      }

      if (status == 'Berhasil') {
        confirmedReservations++;
      }

      if (status == 'Berhasil' || status == 'Selesai') {
        totalRevenue += harga;
      }
    }

    debugPrint('DASHBOARD FIREBASE BERHASIL DIMUAT');

    return {
      'total_reservations': totalReservations,
      'pending_reservations': pendingReservations,
      'confirmed_reservations': confirmedReservations,
      'total_revenue': totalRevenue,
    };
  } catch (e) {
    debugPrint('FETCH STATS FIREBASE ERROR: $e');
    return null;
  }
}

  // ---------- RESERVATIONS ----------
  static Future<List<Map<String, dynamic>>> fetchReservations({
    int? userId,
    String? status,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return [];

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
      return [];
    }
  }

  static Future<List<String>> fetchArrivalTimes() async {
    final times = <String>[];

    for (int hour = 12; hour <= 22; hour++) {
      for (int minute = 0; minute < 60; minute += 30) {
        if (hour == 22 && minute > 0) break;

        times.add(
          '${hour.toString().padLeft(2, '0')}:'
          '${minute.toString().padLeft(2, '0')}',
        );
      }
    }

    return times;
  }

  static Future<bool> createReservation({
    int? userId,
    required String customerName,
    required int roomId,
    required String tanggal,
    required String waktu,
    required String jumlahOrang,
    String catatan = '',
    int totalHarga = 0,
    List<Map<String, dynamic>> items = const [],
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      debugPrint('PROSES RESERVASI DIMULAI');

      if (user == null) {
        debugPrint('ERROR: User Firebase belum login');
        return false;
      }

      debugPrint('USER UID: ${user.uid}');

      final db = FirebaseFirestore.instance;

      final userDoc = await db.collection('users').doc(user.uid).get();

      final roomDoc = await db.collection('rooms').doc(roomId.toString()).get();

      final userData = userDoc.data();
      final roomData = roomDoc.data();

      if (userData == null) {
        debugPrint('ERROR: Data pengguna tidak ditemukan');
        return false;
      }

      if (roomData == null) {
        debugPrint('ERROR: Data ruangan tidak ditemukan');
        return false;
      }

      String jamMulai = waktu.trim();
      String jamSelesai = '';

      if (jamMulai.contains('-')) {
        final parts = jamMulai.split('-');
        jamMulai = parts[0].trim();
        jamSelesai = parts[1].trim();
      }

      final jumlah = int.tryParse(jumlahOrang);

      if (jumlah == null || jumlah <= 0) return false;
      // Menghitung jam selesai (durasi 2 jam)
      final timeParts = jamMulai.split(':');
      final startHour = int.parse(timeParts[0]);
      final startMinute = int.parse(timeParts[1]);

      final endTime = DateTime(
        2000,
        1,
        1,
        startHour,
        startMinute,
      ).add(const Duration(hours: 2));

      jamSelesai = '${endTime.hour.toString().padLeft(2, '0')}:'
          '${endTime.minute.toString().padLeft(2, '0')}';

// Menghitung harga ruangan
      final hargaRuangan = (roomData['harga_per_jam'] as num).toInt() * 2;

// Menghitung harga dan detail menu
      int totalMenu = 0;
      final detailItems = <Map<String, dynamic>>[];

      for (final item in items) {
        final menuDoc = await db
            .collection('menu')
            .doc(item['menu_item_id'].toString())
            .get();

        final menuData = menuDoc.data();

        if (menuData == null) {
          throw Exception('Menu tidak ditemukan');
        }

        final qty = (item['jumlah'] as num).toInt();
        final harga = (menuData['harga'] as num).toInt();

        if (qty <= 0) {
          throw Exception('Jumlah menu tidak valid');
        }

        final subtotal = harga * qty;
        totalMenu += subtotal;

        detailItems.add({
          'menu_item_id': item['menu_item_id'],
          'nama': menuData['nama'],
          'kategori': menuData['kategori'],
          'harga': harga,
          'jumlah': qty,
          'subtotal': subtotal,
          'gambar': menuData['gambar'],
        });
      }

      final totalReservasi = hargaRuangan + totalMenu;

      final reservation = db.collection('reservations').doc();
      debugPrint('RESERVASI BERHASIL DISIMPAN');
      debugPrint('ID RESERVASI: ${reservation.id}');

      await reservation.set({
        'id': reservation.id,
        'user_id': user.uid,
        'room_id': roomId,
        'customer_name': customerName,
        'tanggal': tanggal,
        'jam_mulai': jamMulai,
        'jam_selesai': jamSelesai,
        'jumlah_orang': jumlah,
        'catatan': catatan,
        'total_harga': totalReservasi,
        'status': 'Berhasil',
        'nama_ruangan': roomData['nama_ruangan'],
        'room_gambar': roomData['gambar'],
        'user_nama': userData['nama'],
        'user_email': user.email,
        'items': detailItems,
        'createdAt': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      debugPrint('CREATE RESERVATION FIREBASE ERROR: $e');
      return false;
    }
  }

  static Future<bool> updateReservationStatus(
    Object id,
    String status,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('reservations')
          .doc(id.toString())
          .update({
        'status': status,
      });

      debugPrint('STATUS BERHASIL DIPERBARUI');

      return true;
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
  /// Upload file bukti bayar untuk reservasi [reservationId].
  /// Mengembalikan (success, message).
  static Future<({bool success, String message})> uploadBuktiBayar({
    required int reservationId,
    required XFile file,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/reservations/$reservationId/bukti');
      final request = http.MultipartRequest('POST', uri);

      // Baca bytes (kompatibel web & mobile)
      final bytes = await file.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes(
          'bukti',
          bytes,
          filename: file.name,
        ),
      );

      final streamed =
          await request.send().timeout(const Duration(seconds: 30));
      final res = await http.Response.fromStream(streamed);

      if (res.statusCode == 200 || res.statusCode == 201) {
        return (success: true, message: 'Bukti bayar berhasil diunggah.');
      }
      // Coba baca pesan error dari body JSON kalau ada
      try {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        return (
          success: false,
          message:
              (body['message'] ?? 'Gagal mengunggah bukti bayar.').toString(),
        );
      } catch (_) {
        return (
          success: false,
          message: 'Gagal mengunggah bukti bayar (${res.statusCode}).'
        );
      }
    } on SocketException {
      return (success: false, message: 'Tidak bisa terhubung ke server.');
    } on http.ClientException {
      return (success: false, message: 'Tidak bisa terhubung ke server.');
    } catch (e) {
      debugPrint('UPLOAD BUKTI ERROR: $e');
      return (success: false, message: 'Terjadi kesalahan saat upload.');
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
  required int hargaPerJam,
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
      'harga_per_jam': hargaPerJam,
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
  required int hargaPerJam,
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
      'harga_per_jam': hargaPerJam,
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
  }) async {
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
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('menu')
          .doc(id.toString())
          .update({
        'nama': nama,
        'kategori': kategori,
        'harga': harga,
        if (gambar != null) 'gambar': gambar,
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
