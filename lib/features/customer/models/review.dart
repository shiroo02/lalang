class Review {
  const Review({
    required this.name,
    required this.rating,
    required this.text,
    required this.dateLabel,
    required this.postedAt,
  });

  final String name;
  final int rating; // 1..5
  final String text;
  final String dateLabel;
  final DateTime postedAt;
}
