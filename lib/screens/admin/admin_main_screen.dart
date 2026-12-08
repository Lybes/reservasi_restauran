import '../../widgets/tabebuya_brand.dart';
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/ui.dart';
import '../login_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_menu_screen.dart';
import 'admin_reservasi_screen.dart';
import 'admin_ruangan_screen.dart';

/// Padanan MainScreen pelanggan untuk role Admin.
/// Menggunakan model UI, navigasi, dan styling yang sama dengan MainScreen pelanggan.
class AdminMainScreen extends StatefulWidget {
  const AdminMainScreen({super.key});

  @override
  State<AdminMainScreen> createState() => _AdminMainScreenState();
}

class _AdminMainScreenState extends State<AdminMainScreen> {
  int _index = 0;

  int _dashboardVisit = 0;
  int _reservationsVisit = 0;
  void goToTab(int index) => setState(() {
        if (index == 0) _dashboardVisit++;
        if (index == 1) _reservationsVisit++;
        _index = index;
      });

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Keluar dari Akun Admin?',
          style:
              TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
        content: const Text(
          'Anda akan keluar dari sesi administrator.',
          style: TextStyle(color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal',
                style: TextStyle(color: AppColors.textMuted)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.cancel),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await ApiService.logout();
      } catch (_) {
        if (mounted) showMessage(context, 'Gagal keluar dari akun admin.');
        return;
      }
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              TabebuyaBrand(onHome: () => goToTab(0)),
              const SizedBox(width: 8),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.fieldBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.primary),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  child: Text('ADMIN',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
              tooltip: 'Keluar',
              onPressed: _logout,
              icon: const Icon(Icons.logout)),
        ],
      ),
      body: IndexedStack(index: _index, children: [
        AdminDashboardScreen(
          key: ValueKey('dashboard-$_dashboardVisit'),
          onGoToReservasi: () => goToTab(1),
          onGoToMenu: () => goToTab(2),
          onGoToRuangan: () => goToTab(3),
        ),
        AdminReservasiScreen(key: ValueKey('reservations-$_reservationsVisit')),
        const AdminMenuScreen(),
        const AdminRuanganScreen(),
      ]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        selectedIndex: _index,
        onDestinationSelected: goToTab,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Beranda'),
          NavigationDestination(
              icon: Icon(Icons.edit_calendar_outlined),
              selectedIcon: Icon(Icons.edit_calendar),
              label: 'Kelola Reservasi'),
          NavigationDestination(
              icon: Icon(Icons.restaurant_menu_outlined),
              selectedIcon: Icon(Icons.restaurant_menu),
              label: 'Kelola Menu'),
          NavigationDestination(
              icon: Icon(Icons.table_restaurant_outlined),
              selectedIcon: Icon(Icons.table_restaurant),
              label: 'Kelola Ruangan'),
        ],
      ),
    );
  }
}
