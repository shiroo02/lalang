import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../models/umkm.dart';
import 'category_icon.dart';

enum UmkmCardStyle { row, vertical, highlighted }

/// Komponen UMKM Card tunggal dengan 3 varian:
/// - `UmkmCard.row`         : baris ringkas (Home "Toko"/"Jasa", daftar hasil scan)
/// - `UmkmCard.vertical`    : kartu foto di atas (Home "UMKM pilihan")
/// - `UmkmCard.highlighted` : kartu terpilih + tombol "Lihat rute" (hasil scan)
class UmkmCard extends StatelessWidget {
  const UmkmCard.row({
    super.key,
    required this.umkm,
    this.onTap,
    this.showRating = true,
    this.leadingSize = 72,
  })  : style = UmkmCardStyle.row,
        onRouteTap = null,
        onFavoriteTap = null,
        isFavorite = false;

  const UmkmCard.vertical({
    super.key,
    required this.umkm,
    this.onTap,
    this.onFavoriteTap,
    this.isFavorite = false,
  })  : style = UmkmCardStyle.vertical,
        onRouteTap = null,
        showRating = true,
        leadingSize = 72;

  const UmkmCard.highlighted({
    super.key,
    required this.umkm,
    this.onTap,
    this.onRouteTap,
  })  : style = UmkmCardStyle.highlighted,
        onFavoriteTap = null,
        isFavorite = false,
        showRating = true,
        leadingSize = 88;

  final Umkm umkm;
  final UmkmCardStyle style;
  final VoidCallback? onTap;
  final VoidCallback? onRouteTap;
  final VoidCallback? onFavoriteTap;
  final bool isFavorite;

  /// Khusus varian row: tampilkan baris rating, atau ringkasan jarak langsung.
  final bool showRating;
  final double leadingSize;

  @override
  Widget build(BuildContext context) {
    switch (style) {
      case UmkmCardStyle.row:
        return _buildRow();
      case UmkmCardStyle.vertical:
        return _buildVertical();
      case UmkmCardStyle.highlighted:
        return _buildHighlighted();
    }
  }

  Widget _shell({
    required Widget child,
    required double radius,
    Color borderColor = AppColors.border,
    double borderWidth = 1,
  }) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: borderColor, width: borderWidth),
      ),
      child: InkWell(onTap: onTap, child: child),
    );
  }

  // ---------- row ----------
  Widget _buildRow() {
    return _shell(
      radius: 20,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            _UmkmImage(umkm: umkm, width: leadingSize, height: leadingSize, radius: 16),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    umkm.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: showRating ? 16 : 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (showRating) ...[
                    Text(
                      umkm.tagline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _MetaLine(umkm: umkm, showStatus: true),
                  ] else
                    Text(
                      '${umkm.tagline} · ${Formatters.meters(umkm.distanceMeters)} langsung',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  // ---------- vertical ----------
  Widget _buildVertical() {
    final subtitle = umkm.priceFrom == null
        ? umkm.tagline
        : '${umkm.tagline} · ${umkm.priceFrom}';

    return _shell(
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              _UmkmImage(
                umkm: umkm,
                width: double.infinity,
                height: 130,
                radius: 0,
              ),
              Positioned(
                top: 10,
                right: 10,
                child: GestureDetector(
                  onTap: onFavoriteTap,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      size: 18,
                      color: isFavorite ? AppColors.primary : AppColors.navy,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  umkm.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                _MetaLine(umkm: umkm, showStatus: false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- highlighted ----------
  Widget _buildHighlighted() {
    final subtitle = umkm.priceFrom == null
        ? umkm.tagline
        : '${umkm.tagline} · ${umkm.priceFrom}';

    return _shell(
      radius: 24,
      borderColor: AppColors.primary,
      borderWidth: 1.5,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _UmkmImage(
                  umkm: umkm,
                  width: leadingSize,
                  height: leadingSize,
                  radius: 16,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        umkm.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 16, color: AppColors.star),
                          const SizedBox(width: 4),
                          Text(
                            Formatters.rating(umkm.rating),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            umkm.statusLabel,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.success,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${Formatters.meters(umkm.distanceMeters)} dari kamu · jarak langsung',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Lihat rute',
              leadingIcon: Icons.alt_route,
              height: 52,
              onPressed: onRouteTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.umkm, required this.showStatus});

  final Umkm umkm;
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.star_border_rounded, size: 17, color: AppColors.star),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            '${Formatters.rating(umkm.rating)} · ${Formatters.meters(umkm.distanceMeters)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.navy,
            ),
          ),
        ),
        if (showStatus) ...[
          const SizedBox(width: 8),
          Container(
            width: 5,
            height: 5,
            decoration: const BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            umkm.statusLabel,
            style: const TextStyle(fontSize: 12, color: AppColors.success),
          ),
        ],
      ],
    );
  }
}

/// Foto UMKM; jika tidak ada / gagal dimuat, tampil ubin ikon kategori.
class _UmkmImage extends StatelessWidget {
  const _UmkmImage({
    required this.umkm,
    required this.width,
    required this.height,
    required this.radius,
  });

  final Umkm umkm;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    Widget iconTile() => Container(
          width: width,
          height: height,
          color: AppColors.primaryLight,
          alignment: Alignment.center,
          child: CategoryIcon(
            umkm.category,
            color: AppColors.primary,
            size: height.isFinite ? height * 0.42 : 40,
          ),
        );

    final asset = umkm.photoAsset;
    final url = umkm.coverUrl;
    final child = url != null
        ? Image.network(
            url,
            width: width,
            height: height,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) =>
                progress == null ? child : iconTile(),
            errorBuilder: (_, __, ___) => iconTile(),
          )
        : asset == null
        ? iconTile()
        : Image.asset(
            asset,
            width: width,
            height: height,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => iconTile(),
          );

    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: child);
  }
}
