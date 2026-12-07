import '../../widgets/tabebuya_brand.dart';
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../theme/app_colors.dart';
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
  void goToTab(int index) => setState(() {
        if (index == 0) _dashboardVisit++;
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
      await ApiService.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 960;
    const destinations = [
      (Icons.dashboard_outlined, 'Beranda'),
      (Icons.calendar_month_outlined, 'Reservasi'),
      (Icons.restaurant_menu, 'Menu'),
      (Icons.table_restaurant_outlined, 'Ruangan'),
    ];
    final pages = IndexedStack(index: _index, children: [
      AdminDashboardScreen(
          key: ValueKey(_dashboardVisit),
          onGoToReservasi: () => goToTab(1),
          onGoToMenu: () => goToTab(2),
          onGoToRuangan: () => goToTab(3)),
      const AdminReservasiScreen(),
      const AdminMenuScreen(),
      const AdminRuanganScreen(),
    ]);
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: wide
          ? null
          : AppBar(
              title: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: TabebuyaBrand(onHome: () => goToTab(0))),
              backgroundColor: AppColors.pageBg,
              actions: [
                  IconButton(
                      tooltip: 'Keluar',
                      onPressed: _logout,
                      icon: const Icon(Icons.logout))
                ]),
      body: wide
          ? Row(children: [
              Material(
                  color: Colors.white,
                  child: Container(
                      width: 220,
                      padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
                      child: SafeArea(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            FittedBox(
                                fit: BoxFit.scaleDown,
                                child: TabebuyaBrand(onHome: () => goToTab(0))),
                            const SizedBox(height: 36),
                            for (var i = 0; i < destinations.length; i++)
                              Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: ListTile(
                                      selected: i == _index,
                                      selectedTileColor: AppColors.fieldBg,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14)),
                                      leading: Icon(destinations[i].$1),
                                      title: Text(destinations[i].$2),
                                      onTap: () => goToTab(i))),
                            const Spacer(),
                            const Divider(),
                            ListTile(
                                leading: const Icon(Icons.logout),
                                title: const Text('Keluar'),
                                onTap: _logout),
                          ])))),
              Expanded(child: pages),
            ])
          : pages,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: goToTab,
              destinations: [
                  for (final destination in destinations)
                    NavigationDestination(
                        icon: Icon(destination.$1), label: destination.$2)
                ]),
    );
  }
}
