import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../customer/data/reviews_store.dart';
import '../../../customer/models/review.dart';
import '../../models/lapak.dart';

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

  @override
  void initState() {
    super.initState();
    ReviewsStore.instance.load(widget.lapak.id);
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
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          const ScreenHeader(showBack: true, title: 'Ulasan Lapak'),
          Expanded(
            child: ListenableBuilder(
              listenable: ReviewsStore.instance,
              builder: (context, _) {
                final all = ReviewsStore.instance.forLapak(widget.lapak.id);
                if (all == null) {
                  return Center(
                    child:
                        Text(ReviewsStore.instance.statusFor(widget.lapak.id)),
                  );
                }
                final total = all.length;
                final average = total == 0
                    ? 0.0
                    : all.fold<int>(0, (a, r) => a + r.rating) / total;
                int count(int star) => all.where((r) => r.rating == star).length;
                final low = all.where((r) => r.rating <= 3).length;
                final shown = _sorted(all.where(_matches).toList());

                final String listTitle;
                switch (_filter) {
                  case _Filter.all:
                    listTitle = 'Semua ulasan (${shown.length})';
                  case _Filter.five:
                    listTitle = 'Ulasan 5 ★ (${shown.length})';
                  case _Filter.four:
                    listTitle = 'Ulasan 4 ★ (${shown.length})';
                  case _Filter.low:
                    listTitle = 'Ulasan ≤3 ★ (${shown.length})';
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                  children: [
                    Text(
                      widget.lapak.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Ringkasan rating
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                total == 0 ? '–' : Formatters.rating(average),
                                style: const TextStyle(
                                  fontSize: 44,
                                  height: 1.1,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'dari 5 bintang',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$total ulasan',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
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
                                    count: count(star),
                                    total: total,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    const Text(
                      'Filter penilaian',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: 'Semua ($total)',
                            selected: _filter == _Filter.all,
                            onTap: () => setState(() => _filter = _Filter.all),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: '5 ★ (${count(5)})',
                            selected: _filter == _Filter.five,
                            onTap: () => setState(() => _filter = _Filter.five),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: '4 ★ (${count(4)})',
                            selected: _filter == _Filter.four,
                            onTap: () => setState(() => _filter = _Filter.four),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: '≤3 ★ ($low)',
                            selected: _filter == _Filter.low,
                            onTap: () => setState(() => _filter = _Filter.low),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            listTitle,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                        PopupMenuButton<_Sort>(
                          onSelected: (v) => setState(() => _sort = v),
                          itemBuilder: (_) => [
                            for (final s in _Sort.values)
                              PopupMenuItem(value: s, child: Text(s.label)),
                          ],
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _sort.label,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const Icon(Icons.keyboard_arrow_down,
                                    size: 18, color: AppColors.primary),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (shown.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            'Belum ada ulasan pada penilaian ini.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      )
                    else
                      for (final r in shown) _ReviewCard(review: r),
                    if (shown.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Semua ${shown.length} ulasan sudah ditampilkan.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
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
          SizedBox(
            width: 30,
            child: Row(
              children: [
                Text(
                  '$star',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.star_rounded, size: 13, color: AppColors.star),
              ],
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 6,
                backgroundColor: const Color(0xFFE6EDF7),
                valueColor: const AlwaysStoppedAnimation(AppColors.primary),
              ),
            ),
          ),
          SizedBox(
            width: 22,
            child: Text(
              '$count',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.navy,
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final Review review;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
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
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
              Text(
                Formatters.timeAgo(review.postedAt),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Icon(
                  i <= review.rating
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  size: 20,
                  color: AppColors.star,
                ),
            ],
          ),
          if (review.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              review.text,
              style: const TextStyle(
                fontSize: 14.5,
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
