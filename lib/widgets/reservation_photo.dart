import 'dart:typed_data';

import 'package:flutter/material.dart';

class ReservationPhoto extends StatelessWidget {
  const ReservationPhoto(this.filename,
      {super.key,
      this.fit = BoxFit.cover,
      this.radius = 12,
      this.aspectRatio = 16 / 9,
      this.bytes,
      this.placeholderIcon});
  final String? filename;
  final BoxFit fit;
  final double radius;
  final double aspectRatio;
  final Uint8List? bytes;
  final IconData? placeholderIcon;

  @override
  Widget build(BuildContext context) {
    const fallback = 'assets/images/restaurant.png';
    final name = filename?.trim().replaceAll('\\', '/').split('/').last;
    Widget placeholder() => placeholderIcon == null
        ? Image.asset(fallback, fit: fit, excludeFromSemantics: true)
        : ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            child: Center(child: Icon(placeholderIcon)),
          );
    final asset = name == null || name.isEmpty
        ? placeholder()
        : Image.asset('assets/images/$name',
            fit: fit,
            excludeFromSemantics: true,
            errorBuilder: (_, __, ___) => placeholder());
    final photo = bytes;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: photo == null
            ? asset
            : Image.memory(photo,
                fit: fit,
                excludeFromSemantics: true,
                errorBuilder: (_, __, ___) => asset),
      ),
    );
  }
}
