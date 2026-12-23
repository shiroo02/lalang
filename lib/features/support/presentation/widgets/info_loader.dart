import 'package:flutter/material.dart';

import '../../../admin/data/admin_models.dart' show InfoItem;
import '../../data/info_repository.dart';

/// Memuat informasi terbit sekali. Gagal dimuat = daftar kosong, sehingga
/// layar memakai teks cadangan di SupportContent.
class InfoLoader extends StatefulWidget {
  const InfoLoader({super.key, required this.builder});

  final Widget Function(BuildContext context, List<InfoItem> items) builder;

  @override
  State<InfoLoader> createState() => _InfoLoaderState();
}

class _InfoLoaderState extends State<InfoLoader> {
  late final Future<List<InfoItem>> _items = InfoRepository.published();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _items,
      builder: (context, snap) =>
          snap.connectionState != ConnectionState.done
              ? const Center(child: CircularProgressIndicator())
              : widget.builder(context, snap.data ?? const []),
    );
  }
}
