import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/backend/storage_urls.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/status_chip.dart';

/// Grid 3 kolom untuk unggah foto. `photos[i] == null` berarti slot kosong.
/// Slot terisi (selalu rapat di depan) menampilkan foto + tombol hapus (x);
/// hanya satu slot kosong yang tampil.
class PhotoUploadGrid extends StatelessWidget {
  const PhotoUploadGrid({
    super.key,
    required this.photos,
    required this.onAdd,
    required this.onRemove,
  });

  /// Slot: `null` = kosong, `Uint8List` = foto baru, `String` = path foto
  /// yang sudah tersimpan di Storage.
  final List<Object?> photos;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (final (i, photo) in photos.indexed)
          if (photo != null)
            _PhotoSlot(
              photo: photo,
              cover: i == 0,
              onRemove: () => onRemove(i),
            ),
        if (photos.contains(null)) _EmptySlot(onTap: onAdd),
      ],
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: CustomPaint(
        painter: _DashedRRectPainter(color: AppColors.border, radius: 18),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.fieldFill,
            borderRadius: BorderRadius.circular(18),
          ),
          alignment: Alignment.center,
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_photo_alternate_outlined,
                size: 28,
                color: AppColors.primary,
              ),
              SizedBox(height: 6),
              Flexible(
                child: Text(
                  'Tambah foto',
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppText.caption,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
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

class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({
    required this.photo,
    required this.cover,
    required this.onRemove,
  });

  final Object photo;

  /// Foto pertama = sampul lapak atau kabar.
  final bool cover;
  final VoidCallback onRemove;

  Widget _broken() => Container(
        color: AppColors.primaryLight,
        alignment: Alignment.center,
        child: const Icon(
          Icons.broken_image_outlined,
          size: 34,
          color: AppColors.primary,
        ),
      );

  Widget _image() {
    final p = photo;
    if (p is Uint8List) {
      return Image.memory(
        p,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _broken(),
      );
    }
    return Image.network(
      StorageUrls.lapakPhoto(p as String),
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : Container(color: AppColors.primaryLight),
      errorBuilder: (_, __, ___) => _broken(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _image(),
          if (cover)
            const Positioned(
              left: 6,
              bottom: 6,
              child: StatusChip(
                label: 'Sampul',
                background: Colors.white,
                foreground: AppColors.primary,
              ),
            ),
          Positioned(
            top: 2,
            right: 2,
            child: IconButton(
              tooltip: 'Hapus foto',
              onPressed: onRemove,
              iconSize: 16,
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.navy,
                fixedSize: const Size.square(28),
                minimumSize: const Size.square(28),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  static const double _dash = 6;
  static const double _gap = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + _dash), paint);
        distance += _dash + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter old) =>
      old.color != color || old.radius != radius;
}
