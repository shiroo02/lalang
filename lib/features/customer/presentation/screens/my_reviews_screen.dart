import 'package:flutter/material.dart';

import '../../../../core/backend/auth_service.dart';
import '../../../../core/lbs/location_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../data/reviews_repository.dart';
import '../../data/umkm_repository.dart';
import '../../models/review.dart';
import '../../models/umkm.dart';
import '../widgets/umkm_image.dart';
import 'detail_lapak_screen.dart';

/// Daftar ulasan yang diposting pengguna (satu per usaha).
/// Dibuka dari notifikasi "Ulasan Berhasil Diposting!" dan menu Akun.
class MyReviewsScreen extends StatefulWidget {
  const MyReviewsScreen({super.key, this.highlightUmkmId});

  /// Usaha yang disorot (dari notifikasi).
  final String? highlightUmkmId;

  @override
  State<MyReviewsScreen> createState() => _MyReviewsScreenState();
}

class _MyReviewsScreenState extends State<MyReviewsScreen> {
  final _future = _load();

  static Future<(List<Review>, Map<String, Umkm>)> _load() async {
    final reviews = await ReviewsRepository.mine();
    final loc = LocationStore.instance.last;
    final lapak = await UmkmRepository.byIds(
      [for (final r in reviews) r.umkmId],
      lat: loc?.latitude,
      lon: loc?.longitude,
    );
    return (reviews, {for (final u in lapak) u.id: u});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          const ScreenHeader(
            showBack: true,
            title: 'Ulasan Saya',
            subtitle: 'Lalang · Ulasan yang kamu posting',
          ),
          Expanded(
            child: FutureBuilder(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(AuthService.messageFor(snapshot.error!)),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final (reviews, lapak) = snapshot.data!;
                if (reviews.isEmpty) return const _EmptyReviews();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  children: [
                    Text(
                      '${reviews.length} ulasan',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final r in reviews)
                      _MyReviewCard(
                        umkm: lapak[r.umkmId],
                        review: r,
                        highlighted: r.umkmId == widget.highlightUmkmId,
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MyReviewCard extends StatelessWidget {
  const _MyReviewCard({
    required this.umkm,
    required this.review,
    required this.highlighted,
  });

  final Umkm? umkm;
  final Review review;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final u = umkm;
    final r = review;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: highlighted ? AppColors.primary : AppColors.border,
          width: highlighted ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            onTap: u == null
                ? null
                : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DetailLapakScreen(umkm: u),
                      ),
                    ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  if (u != null)
                    UmkmImage(
                      asset: u.photoAsset,
                      url: u.coverUrl,
                      category: u.category,
                      width: 52,
                      height: 52,
                      radius: 14,
                    ),
                  if (u != null) const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          u?.name ?? 'Usaha tidak ditemukan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          r.hidden
                              ? 'Ulasan disembunyikan admin'
                              : u?.tagline ?? '',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (u != null)
                    const Icon(Icons.chevron_right,
                        color: AppColors.textSecondary),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (var i = 1; i <= 5; i++)
                        Icon(
                          i <= r.rating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 18,
                          color: AppColors.star,
                        ),
                      const Spacer(),
                      Text(
                        Formatters.timeAgo(r.postedAt),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  if (r.text.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      r.text,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyReviews extends StatelessWidget {
  const _EmptyReviews();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.rate_review_outlined,
                size: 56, color: AppColors.textSecondary),
            SizedBox(height: 16),
            Text(
              'Belum ada ulasan.',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Ulasan yang kamu tulis untuk UMKM dan jasa akan muncul di sini.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
