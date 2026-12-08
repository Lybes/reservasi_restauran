import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'reservation_photo.dart';

const editorialTitle = TextStyle(
    fontFamily: 'serif',
    fontSize: 30,
    height: 1.12,
    color: AppColors.textDark,
    letterSpacing: -0.7);

class RestaurantBanner extends StatelessWidget {
  const RestaurantBanner(
      {super.key,
      required this.title,
      required this.photo,
      this.caption,
      this.action});
  final String title, photo;
  final String? caption;
  final Widget? action;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(children: [
          Positioned.fill(
              child: Image.asset('assets/images/$photo',
                  fit: BoxFit.cover,
                  alignment: const Alignment(.4, 0),
                  excludeFromSemantics: true)),
          const Positioned.fill(
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
            colors: [Color(0xF037241B), Color(0xB5293946), Color(0x33244963)],
          )))),
          Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                    minHeight: 104, minWidth: double.infinity),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (caption != null) ...[
                        Text(caption!,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w500)),
                        const SizedBox(height: 7)
                      ],
                      Text(title,
                          style: editorialTitle.copyWith(
                              color: Colors.white, fontSize: 36)),
                      if (action != null) ...[
                        const SizedBox(height: 14),
                        action!
                      ],
                    ]),
              )),
        ]),
      );
}

class RestaurantPage extends StatelessWidget {
  const RestaurantPage({super.key, required this.children, this.onRefresh});
  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
        padding:
            EdgeInsets.all(MediaQuery.sizeOf(context).width < 650 ? 16 : 28),
        physics: const AlwaysScrollableScrollPhysics(),
        children: children);
    return SafeArea(
        child: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: onRefresh == null
                    ? list
                    : RefreshIndicator(onRefresh: onRefresh!, child: list))));
  }
}

class CatalogWrap extends StatelessWidget {
  const CatalogWrap({super.key, required this.children, this.minWidth = 290});
  final List<Widget> children;
  final double minWidth;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, bounds) {
        const gap = 16.0;
        final columns =
            ((bounds.maxWidth + gap) / (minWidth + gap)).floor().clamp(1, 3);
        final width = (bounds.maxWidth - (columns - 1) * gap) / columns;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          for (final child in children) SizedBox(width: width, child: child)
        ]);
      });
}

class RestaurantEmpty extends StatelessWidget {
  const RestaurantEmpty(this.message, this.icon, {super.key});
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.divider)),
      child: Column(children: [
        CircleAvatar(
            backgroundColor: AppColors.fieldBg,
            foregroundColor: AppColors.primary,
            child: Icon(icon)),
        const SizedBox(height: 12),
        Text(message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted)),
      ]));
}

class CatalogSearch extends StatelessWidget {
  const CatalogSearch({super.key, required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => TextField(
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.divider)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.divider)),
      ));
}

class CatalogFilters extends StatelessWidget {
  const CatalogFilters(
      {super.key,
      required this.options,
      required this.selected,
      required this.onSelect});
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(children: [
        for (final value in options)
          Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(value),
                selected: selected == value,
                showCheckmark: false,
                selectedColor: AppColors.primary,
                backgroundColor: Colors.white,
                shape: const StadiumBorder(),
                side: const BorderSide(color: AppColors.divider),
                labelStyle: TextStyle(
                    color:
                        selected == value ? Colors.white : AppColors.textDark),
                onSelected: (_) => onSelect(value),
              )),
      ]));
}

class DiningCard extends StatelessWidget {
  const DiningCard(
      {super.key,
      required this.image,
      required this.title,
      required this.detail,
      required this.action,
      this.photo,
      this.placeholderIcon,
      this.showFullPhoto = false,
      this.description = ''});
  final bool showFullPhoto;
  final String image, title, detail, description;
  final Uint8List? photo;
  final IconData? placeholderIcon;
  final Widget action;
  @override
  Widget build(BuildContext context) => Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.divider)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ReservationPhoto(image,
            bytes: photo,
            placeholderIcon: placeholderIcon,
            radius: 0,
            aspectRatio: showFullPhoto ? 3 / 4 : 16 / 9),
        Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: editorialTitle.copyWith(fontSize: 24)),
              const SizedBox(height: 6),
              Text(detail,
                  style: const TextStyle(
                      color: AppColors.primary, fontWeight: FontWeight.w600)),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(description,
                    style: const TextStyle(color: AppColors.textMuted))
              ],
              const SizedBox(height: 12),
              action,
            ])),
      ]));
}
