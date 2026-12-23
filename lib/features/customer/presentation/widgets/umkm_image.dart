import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../models/business_category.dart';
import 'category_icon.dart';

/// Foto UMKM dari asset; jika tidak ada / gagal dimuat tampil ikon kategori.
class UmkmImage extends StatelessWidget {
  const UmkmImage({
    super.key,
    required this.asset,
    this.url,
    required this.category,
    this.width,
    this.height,
    this.radius = 16,
  });

  final String? asset;

  /// Foto dari jaringan (diutamakan dibanding [asset]).
  final String? url;
  final BusinessCategory category;
  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
          width: width,
          height: height,
          color: AppColors.primaryLight,
          alignment: Alignment.center,
          child: CategoryIcon(category, color: AppColors.primary, size: 36),
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: url != null
          ? Image.network(
              url!,
              width: width,
              height: height,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : placeholder(),
              errorBuilder: (_, __, ___) => placeholder(),
            )
          : asset == null
          ? placeholder()
          : Image.asset(
              asset!,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => placeholder(),
            ),
    );
  }
}
