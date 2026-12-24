import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/button_pair.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../models/umkm.dart';
import 'category_icon.dart';
import 'open_status_chip.dart';

enum UmkmCardStyle { row, vertical, highlighted, saved }

/// Komponen UMKM Card tunggal dengan 4 varian:
/// - `UmkmCard.row`         : baris ringkas (Home "Toko"/"Jasa", daftar hasil scan)
/// - `UmkmCard.vertical`    : kartu foto di atas (Home "UMKM pilihan")
/// - `UmkmCard.highlighted` : kartu terpilih + tombol detail dan rute (peta)
/// - `UmkmCard.saved`       : favorit + tombol hati dan rute (Tersimpan)
class UmkmCard extends StatelessWidget {
  const UmkmCard.row({
    super.key,
    required this.umkm,
    this.onTap,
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
        onRouteTap = null;

  const UmkmCard.highlighted({
    super.key,
    required this.umkm,
    this.onTap,
    this.onRouteTap,
  })  : style = UmkmCardStyle.highlighted,
        onFavoriteTap = null,
        isFavorite = false;

  const UmkmCard.saved({
    super.key,
    required this.umkm,
    this.onTap,
    this.onRouteTap,
    this.onFavoriteTap,
  })  : style = UmkmCardStyle.saved,
        isFavorite = true;

  final Umkm umkm;
  final UmkmCardStyle style;
  final VoidCallback? onTap;
  final VoidCallback? onRouteTap;
  final VoidCallback? onFavoriteTap;
  final bool isFavorite;

  @override
  Widget build(BuildContext context) {
    switch (style) {
      case UmkmCardStyle.row:
        return _buildRow();
      case UmkmCardStyle.vertical:
        return _buildVertical();
      case UmkmCardStyle.highlighted:
        return _buildHighlighted();
      case UmkmCardStyle.saved:
        return _buildSaved();
    }
  }

  Widget _shell({
    required Widget child,
    required double radius,
  }) {
    return Material(
      color: Colors.white,
      elevation: 1,
      shadowColor: AppColors.navy.withValues(alpha: 0.2),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(onTap: onTap, child: child),
    );
  }

  Widget _name() => Text(
        umkm.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: AppText.button,
          fontWeight: FontWeight.w700,
          color: AppColors.navy,
        ),
      );

  Widget _subtitle(String text) => Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: AppText.caption, color: AppColors.textSecondary),
      );

  // ---------- row ----------
  Widget _buildRow() {
    return _shell(
      radius: 24,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            _UmkmImage(umkm: umkm, width: 64, height: 64, radius: 16),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _name(),
                  Row(
                    children: [
                      Expanded(child: _subtitle(umkm.tagline)),
                      const SizedBox(width: 8),
                      OpenStatusChip(umkm),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _MetaLine(umkm: umkm),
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
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              _UmkmImage(
                umkm: umkm,
                width: double.infinity,
                height: 128,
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
                _name(),
                const SizedBox(height: 4),
                _subtitle(subtitle),
                const SizedBox(height: 8),
                _MetaLine(umkm: umkm),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- saved ----------
  Widget _buildSaved() {
    return _shell(
      radius: 24,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                _UmkmImage(umkm: umkm, width: 64, height: 64, radius: 16),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _name(),
                      _subtitle(umkm.tagline),
                      const SizedBox(height: 4),
                      _MetaLine(umkm: umkm),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Hapus dari Tersimpan',
                  onPressed: onFavoriteTap,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.errorLight,
                    foregroundColor: AppColors.error,
                  ),
                  icon: const Icon(Icons.favorite, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                OpenStatusChip(umkm),
                const SizedBox(width: 10),
                Expanded(
                  child: SecondaryButton(
                    label: 'Arahkan Rute',
                    leadingIcon: Icons.directions_outlined,
                    height: 42,
                    onPressed: onRouteTap,
                  ),
                ),
              ],
            ),
          ],
        ),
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
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                _UmkmImage(umkm: umkm, width: 64, height: 64, radius: 16),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _name(),
                      Row(
                        children: [
                          Expanded(child: _subtitle(subtitle)),
                          const SizedBox(width: 8),
                          OpenStatusChip(umkm),
                        ],
                      ),
                      const SizedBox(height: 4),
                      _MetaLine(
                        umkm: umkm,
                        distanceSuffix: ' dari kamu · jarak langsung',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ButtonPair(
              labels: const ['Lihat detail', 'Lihat rute'],
              first: PrimaryButton(
                label: 'Lihat detail',
                height: 46,
                onPressed: onTap,
              ),
              second: SecondaryButton(
                label: 'Lihat rute',
                leadingIcon: Icons.directions_outlined,
                height: 46,
                onPressed: onRouteTap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  const _MetaLine({required this.umkm, this.distanceSuffix = ''});

  final Umkm umkm;
  final String distanceSuffix;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.star_border_rounded,
            size: 17, color: AppColors.accentOrange),
        const SizedBox(width: 3),
        Text(
          Formatters.rating(umkm.rating),
          style: const TextStyle(
            fontSize: AppText.caption,
            fontWeight: FontWeight.w600,
            color: AppColors.navy,
          ),
        ),
        Flexible(
          child: Text(
            '  •  ${Formatters.meters(umkm.distanceMeters)}$distanceSuffix',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: AppText.caption,
              color: AppColors.textSecondary,
            ),
          ),
        ),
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
        : iconTile();

    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: child);
  }
}
