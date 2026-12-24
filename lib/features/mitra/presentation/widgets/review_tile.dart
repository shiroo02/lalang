import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../customer/models/review.dart';

/// Satu ulasan pelanggan di layar Mitra.
class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.name,
                  style: const TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Formatters.timeAgo(review.postedAt),
                style: const TextStyle(
                  fontSize: AppText.caption,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          RatingStars(review.rating),
          if (review.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              review.text,
              style: const TextStyle(
                fontSize: AppText.body,
                height: 1.45,
                color: AppColors.navy,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Lima bintang oranye, terisi sebanyak [rating].
class RatingStars extends StatelessWidget {
  const RatingStars(this.rating, {super.key});

  final int rating;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$rating dari 5 bintang',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              i <= rating ? Icons.star_rounded : Icons.star_border_rounded,
              size: 18,
              color: AppColors.accentOrange,
            ),
        ],
      ),
    );
  }
}
