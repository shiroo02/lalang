import 'package:flutter/material.dart';

import '../../models/business_category.dart';

/// Ikon unggahan admin; jika tidak ada / gagal dimuat tampil ikon bawaan.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon(this.category, {super.key, this.size, this.color});

  final BusinessCategory category;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(category.icon, size: size, color: color);
    final url = category.iconUrl;
    if (url == null) return fallback;
    return Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}
