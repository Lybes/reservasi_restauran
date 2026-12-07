
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../widgets/restaurant_layout.dart';
import '../widgets/catalog_list.dart';
import '../widgets/tabebuya_brand.dart';
import '../theme/app_colors.dart';
import '../models/room.dart';
import '../services/api_service.dart';
import '../widgets/room_card.dart';
import 'login_screen.dart';

/// Padanan BerandaFragment + fragment_beranda.xml.
class BerandaScreen extends StatefulWidget {
  const BerandaScreen({
    super.key,
    required this.onHome,
    required this.onReservasi,
    required this.onPesan,
  });

  final VoidCallback onHome;
  final VoidCallback onReservasi;
  final ValueChanged<int> onPesan;

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  String _userName = 'Pelanggan';

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  // Mengambil nama pengguna dari Firebase Firestore
  Future<void> _loadUser() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final nama = userDoc.data()?['nama'];

      if (nama is String && nama.trim().isNotEmpty && mounted) {
        setState(() => _userName = nama);
      }
    } catch (e) {
      debugPrint('Gagal mengambil nama pengguna: $e');
    }
  }

  // Logout menggunakan Firebase Authentication
  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Anda akan keluar dari akun reservasi Tabebuya.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await FirebaseAuth.instance.signOut();

        if (!mounted) return;

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const LoginScreen(),
          ),
          (route) => false,
        );
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal keluar dari akun.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return RestaurantPage(children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TabebuyaBrand(onHome: widget.onHome),
          IconButton(
            icon: const Icon(
              Icons.logout,
              color: AppColors.textDark,
            ),
            tooltip: 'Keluar',
            onPressed: _logout,
          ),
        ],
      ),
      const SizedBox(height: 18),
      RestaurantBanner(
        title: 'Reservasi meja',
        caption: 'Selamat datang, $_userName',
        photo: 'indoor.png',
        action: FilledButton.tonalIcon(
          onPressed: widget.onReservasi,
          icon: const Icon(
            Icons.calendar_month_outlined,
            size: 18,
          ),
          label: const Text('Buat reservasi'),
        ),
      ),
      const SizedBox(height: 26),
      const Text('Pilih ruangan', style: editorialTitle),
      const SizedBox(height: 14),
      CatalogList(
        load: () => ApiService.fetchRooms(reportError: true),
        empty: 'Belum ada ruangan untuk dipesan.',
        builder: (rows) => CatalogWrap(children: [
          for (final row in rows)
            RoomCard(
              room: Room.fromJson(row),
              onBook: () => widget.onPesan(row['id'] as int),
            ),
        ]),
      ),
    ]);
  }
}
