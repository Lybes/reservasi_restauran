import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class AdminListPage extends StatelessWidget {
  const AdminListPage({
    super.key,
    required this.title,
    required this.controls,
    required this.onRefresh,
    required this.itemCount,
    required this.itemBuilder,
    required this.emptyMessage,
    required this.loading,
    required this.loadFailed,
    this.action,
  });

  final String title;
  final List<Widget> controls;
  final Future<void> Function() onRefresh;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final String emptyMessage;
  final bool loading;
  final bool loadFailed;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                        ),
                        if (action case final button?) ...[
                          const SizedBox(width: 8),
                          button,
                        ],
                      ],
                    ),
                    ...controls,
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.divider),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: onRefresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    physics: const AlwaysScrollableScrollPhysics(),
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemCount:
                        loading || loadFailed || itemCount == 0 ? 1 : itemCount,
                    itemBuilder: (context, index) {
                      if (loading) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (loadFailed) {
                        return Center(
                          child: TextButton.icon(
                            onPressed: onRefresh,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Gagal memuat data. Coba lagi'),
                          ),
                        );
                      }
                      if (itemCount == 0) {
                        return Padding(
                          padding: const EdgeInsets.all(20),
                          child:
                              Text(emptyMessage, textAlign: TextAlign.center),
                        );
                      }
                      return itemBuilder(context, index);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
