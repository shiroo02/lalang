import 'package:flutter/material.dart';

import '../../../../core/backend/storage_urls.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../news/models/lapak_news.dart';

/// Daftar ringkas kabar yang sudah terbit: foto, judul, dan waktu.
class NewsRows extends StatelessWidget {
  const NewsRows({super.key, required this.news});

  final List<LapakNews> news;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (i, n) in news.indexed)
          Container(
            margin: EdgeInsets.only(top: i == 0 ? 0 : 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.fieldFill,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                PhotoThumb(
                  bytes: n.photos.firstOrNull,
                  url: n.photoPaths.isEmpty
                      ? null
                      : StorageUrls.newsPhoto(n.photoPaths.first),
                  size: 52,
                  fallbackIcon: Icons.campaign_outlined,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppText.body,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                          color: AppColors.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Formatters.timeAgo(n.publishedAt),
                        style: const TextStyle(
                          fontSize: AppText.caption,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
