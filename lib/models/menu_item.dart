import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Gabungan MenuModel dan DrinksModel (strukturnya identik).
class MenuItem {
  final int id;
  final String name;
  final String price;
  final String imagePath;
  final Uint8List? photo;

  const MenuItem(this.id, this.name, this.price, this.imagePath, {this.photo});

  static Uint8List? photoFrom(Map<String, dynamic> row) {
    final data = row['gambar_foto'];
    return data is Blob ? data.bytes : null;
  }
}
