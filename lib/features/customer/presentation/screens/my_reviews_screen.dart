import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../data/reviews_store.dart';
import '../../models/umkm.dart';
import '../widgets/umkm_image.dart';
import 'detail_lapak_screen.dart';
import '../../data/discovery_store.dart';
import '../../data/favorites_store.dart';

/// Daftar ulasan yang diposting pengguna, dikelompokkan per usaha.
/// Dibuka dari notifikasi "Ulasan Berhasil Diposting!" dan menu Akun.
class MyReviewsScreen extends StatelessWidget {
  const MyReviewsScreen({super.key, this.highlightUmkmId});

  /// Usaha yang disorot (dari notifikasi).
  final String? highlightUmkmId;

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
            child: ListenableBuilder(
              listenable: ReviewsStore.instance,
              builder: (context, _) {
                final reviews = ReviewsStore.instance.mine;
                if (reviews.isEmpty) return const _EmptyReviews();

                // Kelompokkan per usaha (urutan = ulasan terbaru dulu).
                final groups = <String, List<UserReview>>{};
                for (final r in reviews) {
                  groups.putIfAbsent(r.umkmId, () => []).add(r);
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  children: [
                    Text(
                      '${reviews.length} ulasan di ${groups.length} usaha',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final entry in groups.entries)
                      _UmkmReviewGroup(
                        umkm: _findUmkm(entry.key),
                        reviews: entry.value,
                        highlighted: entry.key == highlightUmkmId,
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

class _UmkmReviewGroup extends StatelessWidget {
  const _UmkmReviewGroup({
    required this.umkm,
    required this.reviews,
    required this.highlighted,
  });

  final Umkm? umkm;
  final List<UserReview> reviews;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final u = umkm;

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
                          '${u?.tagline ?? ''}'
                          '${u == null ? '' : ' · '}${reviews.length} ulasan',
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
          for (final r in reviews) ...[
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

/// Mencari data lapak dari daftar yang sudah dimuat (Beranda / Tersimpan).
Umkm? _findUmkm(String id) {
  final d = DiscoveryStore.instance;
  for (final list in [d.toko, d.umkm, d.jasa, FavoritesStore.instance.items]) {
    for (final u in list) {
      if (u.id == id) return u;
    }
  }
  return null;
}
