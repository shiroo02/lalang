import 'package:flutter/foundation.dart';

import '../models/review.dart';

/// Ulasan yang ditulis pengguna (disimpan sementara di memori).
class UserReview {
  const UserReview({
    required this.umkmId,
    required this.authorName,
    required this.rating,
    required this.text,
    required this.postedAt,
  });

  final String umkmId;
  final String authorName;
  final int rating;
  final String text;
  final DateTime postedAt;
}

/// Ulasan bersifat publik: tetap ada saat berganti akun (DEMO), sehingga
/// ulasan dari Pelanggan juga terlihat oleh Mitra.
/// TODO: implement backend — simpan & ambil ulasan dari Supabase.
class ReviewsStore extends ChangeNotifier {
  ReviewsStore._();

  static final ReviewsStore instance = ReviewsStore._();

  final List<UserReview> _reviews = [];

  /// Semua ulasan, terbaru di atas.
  List<UserReview> get mine => List.unmodifiable(_reviews);

  /// Ulasan mentah untuk satu usaha (dipakai tampilan Mitra).
  List<UserReview> entriesFor(String umkmId) =>
      [for (final r in _reviews) if (r.umkmId == umkmId) r];

  /// Ulasan untuk satu usaha, dalam bentuk siap tampil.
  List<Review> forUmkm(String umkmId) => [        for (final r in _reviews)
        if (r.umkmId == umkmId)
          Review(
            name: r.authorName,
            rating: r.rating,
            text: r.text,
            dateLabel: _label(r.postedAt),
            postedAt: r.postedAt,
          ),
      ];

  void add(UserReview review) {
    _reviews.insert(0, review);
    notifyListeners();
  }

  void clear() {
    _reviews.clear();
    notifyListeners();
  }

  static String _label(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inHours < 1) return '${diff.inMinutes} menit lalu';
    if (diff.inDays < 1) return '${diff.inHours} jam lalu';
    return '${diff.inDays} hari lalu';
  }
}
