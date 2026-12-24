import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../customer/data/reviews_store.dart';
import '../../../customer/models/review.dart';
import '../../data/lapak_store.dart';
import '../../models/lapak.dart';
import '../widgets/choice_pill.dart';
import '../widgets/review_tile.dart';
import '../widgets/section_card.dart';

enum _Filter { all, five, four, low }

enum _Sort {
  newest('Terbaru'),
  oldest('Terlama'),
  highest('Penilaian tertinggi'),
  lowest('Penilaian terendah');

  const _Sort(this.label);

  final String label;
}

/// "Ulasan Lapak" untuk Mitra: ringkasan rating, filter penilaian, urutan,
/// dan daftar ulasan.
class MitraReviewsScreen extends StatefulWidget {
  const MitraReviewsScreen({super.key, required this.lapak});

  final Lapak lapak;

  @override
  State<MitraReviewsScreen> createState() => _MitraReviewsScreenState();
}

class _MitraReviewsScreenState extends State<MitraReviewsScreen> {
  _Filter _filter = _Filter.all;
  _Sort _sort = _Sort.newest;

  late Lapak _lapak = widget.lapak;

  @override
  void initState() {
    super.initState();
    ReviewsStore.instance.load(_lapak.id);
  }

  void _show(Lapak lapak) {
    setState(() {
      _lapak = lapak;
      _filter = _Filter.all;
    });
    ReviewsStore.instance.load(lapak.id);
  }

  bool _matches(Review r) {
    switch (_filter) {
      case _Filter.all:
        return true;
      case _Filter.five:
        return r.rating == 5;
      case _Filter.four:
        return r.rating == 4;
      case _Filter.low:
        return r.rating <= 3;
    }
  }

  List<Review> _sorted(List<Review> list) {
    final copy = [...list];
    switch (_sort) {
      case _Sort.newest:
        copy.sort((a, b) => b.postedAt.compareTo(a.postedAt));
      case _Sort.oldest:
        copy.sort((a, b) => a.postedAt.compareTo(b.postedAt));
      case _Sort.highest:
        copy.sort((a, b) {
          final c = b.rating.compareTo(a.rating);
          return c != 0 ? c : b.postedAt.compareTo(a.postedAt);
        });
      case _Sort.lowest:
        copy.sort((a, b) {
          final c = a.rating.compareTo(b.rating);
          return c != 0 ? c : b.postedAt.compareTo(a.postedAt);
        });
    }
    return copy;
  }

  @override
  Widget build(BuildContext context) {
    final lapaks = LapakStore.instance.items;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false, // hero mengisi area status bar
        child: SingleChildScrollView(
          child: Column(
            children: [
              LalangHero(
                height: 0,
                showBack: true,
                title: const Text('Ulasan Lapak'),
                subtitle: _lapak.name,
              ),
              ListenableBuilder(
                listenable: ReviewsStore.instance,
                builder: (context, _) {
                  final all = ReviewsStore.instance.forLapak(_lapak.id);
                  return Column(
                    children: [
                      ElevatedFormCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (lapaks.length > 1) ...[
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final l in lapaks)
                                    ChoicePill(
                                      label: l.name,
                                      selected: l.id == _lapak.id,
                                      onTap: () => _show(l),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 20),
                            ],
                            if (all == null)
                              Text(ReviewsStore.instance.statusFor(_lapak.id))
                            else
                              _Summary(reviews: all),
                          ],
                        ),
                      ),
                      if (all != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          child: _list(all),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(List<Review> all) {
    int count(int star) => all.where((r) => r.rating == star).length;
    final low = all.where((r) => r.rating <= 3).length;
    final shown = _sorted(all.where(_matches).toList());
    final listTitle = switch (_filter) {
      _Filter.all => 'Semua ulasan (${shown.length})',
      _Filter.five => 'Ulasan 5 ★ (${shown.length})',
      _Filter.four => 'Ulasan 4 ★ (${shown.length})',
      _Filter.low => 'Ulasan ≤3 ★ (${shown.length})',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Filter penilaian',
          style: TextStyle(
            fontSize: AppText.body,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (filter, label) in [
                (_Filter.all, 'Semua (${all.length})'),
                (_Filter.five, '5 ★ (${count(5)})'),
                (_Filter.four, '4 ★ (${count(4)})'),
                (_Filter.low, '≤3 ★ ($low)'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoicePill(
                    label: label,
                    selected: _filter == filter,
                    onTap: () => setState(() => _filter = filter),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SectionCard(
          title: listTitle,
          trailing: PopupMenuButton<_Sort>(
            tooltip: 'Urutkan ulasan',
            onSelected: (v) => setState(() => _sort = v),
            itemBuilder: (_) => [
              for (final s in _Sort.values)
                PopupMenuItem(value: s, child: Text(s.label)),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      _sort.label,
                      style: const TextStyle(
                        fontSize: AppText.body,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down,
                      size: 18, color: AppColors.primary),
                ],
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (shown.isEmpty)
                const Text(
                  'Belum ada ulasan pada penilaian ini.',
                  style: TextStyle(color: AppColors.textSecondary),
                )
              else ...[
                for (final r in shown) ReviewTile(review: r),
                Text(
                  'Semua ${shown.length} ulasan sudah ditampilkan.',
                  style: const TextStyle(
                    fontSize: AppText.caption,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Rata-rata bintang dan sebaran penilaian.
class _Summary extends StatelessWidget {
  const _Summary({required this.reviews});

  final List<Review> reviews;

  @override
  Widget build(BuildContext context) {
    final total = reviews.length;
    final average =
        total == 0 ? 0.0 : reviews.fold<int>(0, (a, r) => a + r.rating) / total;

    return Row(
      children: [
        Column(
          children: [
            Text(
              total == 0 ? '–' : Formatters.rating(average),
              style: const TextStyle(
                fontSize: AppText.display,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 4),
            RatingStars(average.round()),
            const SizedBox(height: 4),
            Text(
              '$total ulasan',
              style: const TextStyle(
                fontSize: AppText.caption,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            children: [
              for (var star = 5; star >= 1; star--)
                _StarBar(
                  star: star,
                  count: reviews.where((r) => r.rating == star).length,
                  total: total,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StarBar extends StatelessWidget {
  const _StarBar({
    required this.star,
    required this.count,
    required this.total,
  });

  final int star;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final fraction = total == 0 ? 0.0 : count / total;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          MediaQuery.withNoTextScaling(
            child: Row(
              children: [
                Text(
                  '$star',
                  style: const TextStyle(
                    fontSize: AppText.caption,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.star_rounded, size: 13, color: AppColors.accentOrange),
                const SizedBox(width: 6),
              ],
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 6,
                backgroundColor: AppColors.fieldFill,
                valueColor: const AlwaysStoppedAnimation(AppColors.accentOrange),
              ),
            ),
          ),
          SizedBox(
            width: 22,
            child: Text(
              '$count',
              textAlign: TextAlign.right,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                fontSize: AppText.caption,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
