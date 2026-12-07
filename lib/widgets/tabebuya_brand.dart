import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class TabebuyaBrand extends StatelessWidget {
  const TabebuyaBrand({super.key, this.onHome});
  final VoidCallback? onHome;
  @override
  Widget build(BuildContext context) {
    final brand = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Image.asset('assets/images/logoresto.png',
                width: 42, height: 42, excludeFromSemantics: true)),
        const SizedBox(width: 10),
        const Text('tabebuya',
            style: TextStyle(
                fontFamily: 'serif',
                fontSize: 28,
                letterSpacing: -1.3,
                color: AppColors.espresso)),
      ],
    );
    if (onHome == null) return brand;
    return Tooltip(
        message: 'Ke beranda',
        child: InkWell(
            onTap: onHome,
            borderRadius: BorderRadius.circular(13),
            child: brand));
  }
}
