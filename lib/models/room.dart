class Room {
  final int? capacity;
  final String name;
  final String description;
  final String imagePath;

  const Room({
    this.capacity,
    required this.name,
    required this.description,
    required this.imagePath,
  });
  factory Room.fromJson(Map<String, dynamic> row) => Room(
        capacity: int.tryParse(row['kapasitas'].toString()),
        name: row['nama_ruangan'].toString(),
        description: row['deskripsi']?.toString() ?? '',
        imagePath: 'assets/images/${row['gambar'] ?? ''}',
      );
}
