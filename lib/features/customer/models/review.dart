/// Satu ulasan dari tabel `reviews`.
class Review {
  const Review({
    required this.id,
    required this.umkmId,
    required this.userId,
    required this.name,
    required this.rating,
    required this.text,
    required this.postedAt,
    this.hidden = false,
  });

  factory Review.fromRow(Map<String, dynamic> r) => Review(
        id: r['id'] as String,
        umkmId: r['lapak_id'] as String,
        userId: r['user_id'] as String?,
        name: r['author_name'] as String,
        rating: (r['rating'] as num).toInt(),
        text: r['body'] as String,
        postedAt: DateTime.parse(r['created_at'] as String).toLocal(),
        hidden: r['hidden'] as bool,
      );

  final String id;
  final String umkmId;

  /// `null` jika akun penulisnya sudah dihapus.
  final String? userId;
  final String name;
  final int rating; // 1..5
  final String text;
  final DateTime postedAt;

  /// Disembunyikan admin: hanya terlihat oleh penulisnya di "Ulasan Saya".
  final bool hidden;
}
