import 'package:flutter/material.dart';

import '../../models/business_category.dart';

/// Ikon unggahan admin; jika tidak ada / gagal dimuat tampil ikon bawaan.
class CategoryIcon extends StatelessWidget {
  CategoryIcon(BusinessCategory category, {super.key, this.size, this.color})
      : icon = category.icon,
        url = category.iconUrl;

  const CategoryIcon.raw(this.icon, this.url, {super.key, this.size, this.color});

  final IconData icon;
  final String? url;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(icon, size: size, color: color);
    final url = this.url;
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
