import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

class ReservasiData {
  final String? id;
  final String namaLengkap;
  final String? email;
  final String tanggalKedatangan;
  final String waktu;
  final String listMenu;
  final String jumlahOrang;
  final String ruangan;
  final String? roomImage;
  final String status;
  final int totalHarga;
  final String? catatan;
  final List<dynamic> items;
  final DateTime? batasBayar;
  final String? buktiBayar;
  final Uint8List? fotoBuktiBayar;
  final String? kodeMeja;
  final int? nomorRuangVvip;
  final String? jenisPembayaran;
  final int? jumlahDibayar;

  const ReservasiData({
    this.id,
    required this.namaLengkap,
    this.email,
    required this.tanggalKedatangan,
    required this.waktu,
    required this.listMenu,
    required this.jumlahOrang,
    required this.ruangan,
    this.roomImage,
    required this.status,
    this.totalHarga = 0,
    this.catatan,
    this.items = const [],
    this.batasBayar,
    this.buktiBayar,
    this.fotoBuktiBayar,
    this.kodeMeja,
    this.nomorRuangVvip,
    this.jenisPembayaran,
    this.jumlahDibayar,
  });

  String get namaRuanganLengkap =>
      nomorRuangVvip == null ? ruangan : '$ruangan · Ruang $nomorRuangVvip';

  factory ReservasiData.fromJson(Map<String, dynamic> json) {
    // Parse items to string summary if listMenu is empty
    String menuText = '';
    final items = json['items'];
    final rawItems = items is List ? items.whereType<Map>().toList() : <Map>[];
    if (rawItems.isNotEmpty) {
      menuText =
          rawItems.map((i) => '${i['nama']} (${i['jumlah']}x)').join(', ');
    } else if (json['catatan'] != null &&
        json['catatan'].toString().isNotEmpty) {
      menuText = json['catatan'].toString();
    } else {
      menuText = 'Tidak ada pesanan menu';
    }

    // Format tanggal
    final rawDate = json['tanggal'];
    String tanggalStr = rawDate is Timestamp
        ? rawDate.toDate().toIso8601String()
        : rawDate?.toString() ?? '';
    if (tanggalStr.contains('T')) {
      tanggalStr = tanggalStr.split('T')[0];
    }

    final jamMulai =
        json['jam_mulai']?.toString().split(':').take(2).join(':') ?? '-';
    final jamSelesai =
        json['jam_selesai']?.toString().split(':').take(2).join(':') ?? '-';

    return ReservasiData(
      id: json['id']?.toString(),
      namaLengkap: (json['customer_name'] ?? json['user_nama'] ?? 'Pelanggan')
          .toString(),
      email: json['user_email']?.toString(),
      tanggalKedatangan: tanggalStr,
      waktu: '$jamMulai - $jamSelesai',
      listMenu: menuText,
      jumlahOrang:
          '${json['kategori_jumlah_orang'] ?? json['jumlah_orang'] ?? '-'} pelanggan',
      roomImage: json['room_gambar']?.toString(),
      ruangan: (json['nama_ruangan'] ?? 'Ruangan tidak tersedia').toString(),
      status: (json['status'] ?? 'Menunggu Konfirmasi').toString(),
      totalHarga: (json['total_harga'] is num)
          ? (json['total_harga'] as num).toInt()
          : num.tryParse(json['total_harga']?.toString() ?? '')?.round() ?? 0,
      catatan: json['catatan']?.toString(),
      items: rawItems,
      batasBayar: switch (json['batas_bayar']) {
        final Timestamp value => value.toDate(),
        final String value => DateTime.tryParse(value),
        _ => null,
      },
      buktiBayar: json['bukti_bayar']?.toString(),
      fotoBuktiBayar: switch (json['bukti_bayar_foto']) {
        final Blob value => value.bytes,
        _ => null,
      },
      kodeMeja: json['kode_meja']?.toString(),
      nomorRuangVvip: int.tryParse(json['nomor_ruang_vvip'].toString()),
      jenisPembayaran: json['jenis_pembayaran']?.toString(),
      jumlahDibayar: int.tryParse(json['jumlah_dibayar'].toString()),
    );
  }

  ReservasiData copyWith({
    String? id,
    String? namaLengkap,
    String? email,
    String? tanggalKedatangan,
    String? waktu,
    String? listMenu,
    String? jumlahOrang,
    String? ruangan,
    String? status,
    int? totalHarga,
    String? catatan,
    List<dynamic>? items,
    DateTime? batasBayar,
    String? buktiBayar,
  }) {
    return ReservasiData(
      id: id ?? this.id,
      namaLengkap: namaLengkap ?? this.namaLengkap,
      email: email ?? this.email,
      tanggalKedatangan: tanggalKedatangan ?? this.tanggalKedatangan,
      waktu: waktu ?? this.waktu,
      listMenu: listMenu ?? this.listMenu,
      jumlahOrang: jumlahOrang ?? this.jumlahOrang,
      ruangan: ruangan ?? this.ruangan,
      roomImage: roomImage,
      status: status ?? this.status,
      totalHarga: totalHarga ?? this.totalHarga,
      catatan: catatan ?? this.catatan,
      items: items ?? this.items,
      batasBayar: batasBayar ?? this.batasBayar,
      buktiBayar: buktiBayar ?? this.buktiBayar,
      fotoBuktiBayar: fotoBuktiBayar,
      kodeMeja: kodeMeja,
      nomorRuangVvip: nomorRuangVvip,
      jenisPembayaran: jenisPembayaran,
      jumlahDibayar: jumlahDibayar,
    );
  }
}
