import 'package:flutter/material.dart';

class CatalogList extends StatefulWidget {
  const CatalogList(
      {super.key,
      required this.load,
      required this.builder,
      required this.empty});
  final Future<List<Map<String, dynamic>>> Function() load;
  final Widget Function(List<Map<String, dynamic>>) builder;
  final String empty;

  @override
  State<CatalogList> createState() => _CatalogListState();
}

class _CatalogListState extends State<CatalogList> {
  late var request = widget.load();
  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: request,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
                child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator()));
          }
          if (snapshot.hasError || snapshot.data!.isEmpty) {
            return Center(
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(snapshot.hasError
                          ? 'Gagal memuat data.'
                          : widget.empty),
                      TextButton.icon(
                          onPressed: () =>
                              setState(() {
                                request = widget.load();
                              }),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Muat ulang')),
                    ])));
          }
          return widget.builder(snapshot.data!);
        },
      );
}
