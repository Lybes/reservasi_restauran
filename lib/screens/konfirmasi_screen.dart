import '../widgets/restaurant_layout.dart';
import '../theme/app_colors.dart';
import 'package:flutter/material.dart';

import '../widgets/primary_button.dart';
import 'main_screen.dart';

/// Padanan KonfirmasiFragment + fragment_konfirmasi.xml.
class KonfirmasiScreen extends StatelessWidget {
  const KonfirmasiScreen({super.key});

  void _keTab(BuildContext context, int tab) {
    final main = MainScreen.of(context);
    Navigator.of(context).popUntil((route) => route.isFirst);
    main.goToTab(tab);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                    radius: 42,
                    backgroundColor: AppColors.fieldBg,
                    child: Icon(Icons.check_rounded,
                        color: AppColors.primary, size: 44)),
                const SizedBox(height: 16),
                const Text(
                  'Reservasi terkirim',
                  textAlign: TextAlign.center,
                  style: editorialTitle,
                ),
                const SizedBox(height: 8),
                const FractionallySizedBox(
                  widthFactor: 0.8,
                  child: Text(
                    'Tim Tabebuya akan memeriksa pesanan Anda. Pantau konfirmasinya di riwayat reservasi.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14),
                  ),
                ),
                const SizedBox(height: 48),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        label: 'Kembali',
                        onPressed: () =>
                            _keTab(context, MainScreenState.tabBeranda),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Cek pesanan',
                        onPressed: () =>
                            _keTab(context, MainScreenState.tabRiwayat),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
