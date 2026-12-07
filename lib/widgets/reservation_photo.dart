import 'package:flutter/material.dart';

class ReservationPhoto extends StatelessWidget {
  const ReservationPhoto(this.filename,
      {super.key,
      this.fit = BoxFit.cover,
      this.radius = 12,
      this.aspectRatio = 16 / 9});
  final String? filename;
  final BoxFit fit;
  final double radius;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    const fallback = 'assets/images/restaurant.png';
    final name = filename?.trim().replaceAll('\\', '/').split('/').last;
    final path =
        name == null || name.isEmpty ? fallback : 'assets/images/$name';
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: Image.asset(path,
            fit: fit,
            excludeFromSemantics: true,
            errorBuilder: (_, __, ___) =>
                Image.asset(fallback, fit: fit, excludeFromSemantics: true)),
      ),
    );
  }
}
