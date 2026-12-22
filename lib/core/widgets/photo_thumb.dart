import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Foto kotak/persegi panjang dari bytes (hasil unggah) atau asset; jika
/// tidak ada / gagal dimuat tampil ikon pengganti.
class PhotoThumb extends StatelessWidget {
  const PhotoThumb({
    super.key,
    this.bytes,
    this.asset,
    this.url,
    this.size = 64,
    this.width,
    this.height,
    this.radius = 16,
    this.fallbackIcon = Icons.storefront_outlined,
  });

  final Uint8List? bytes;
  final String? asset;

  /// Alamat foto di jaringan (mis. Supabase Storage).
  final String? url;
  final double size;
  final double? width;
  final double? height;
  final double radius;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
          color: AppColors.primaryLight,
          alignment: Alignment.center,
          child: Icon(fallbackIcon, color: AppColors.primary, size: 28),
        );

    final Widget image;
    if (bytes != null) {
      image = Image.memory(
        bytes!,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => placeholder(),
      );
    } else if (url != null) {
      image = Image.network(
        url!,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder(),
        errorBuilder: (_, __, ___) => placeholder(),
      );
    } else if (asset != null) {
      image = Image.asset(
        asset!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder(),
      );
    } else {
      image = placeholder();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width ?? size,
        height: height ?? size,
        child: image,
      ),
    );
  }
}
