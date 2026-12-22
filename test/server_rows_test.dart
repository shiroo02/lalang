import 'package:flutter_test/flutter_test.dart';

import '../lib/features/customer/data/search_history_repository.dart';
import '../lib/features/customer/models/app_notification.dart';
import '../lib/features/customer/models/review.dart';
import '../lib/features/news/models/lapak_news.dart';

void main() {
  test('riwayat pencarian: baris, teks, atau kosong', () {
    expect(
      SearchHistoryRepository.parse([
        {'query': 'bakso'},
        'sol sepatu',
      ]),
      ['bakso', 'sol sepatu'],
    );
    expect(SearchHistoryRepository.parse(null), isEmpty);
  });

  test('baris reviews → Review (penulis yang akunnya dihapus = null)', () {
    final r = Review.fromRow({
      'id': 'r1',
      'lapak_id': 'l1',
      'user_id': null,
      'author_name': 'Dina',
      'rating': 4,
      'body': '',
      'hidden': true,
      'created_at': '2026-12-01T00:00:00+00:00',
    });
    expect(r.userId, isNull);
    expect(r.rating, 4);
    expect(r.hidden, isTrue);
    expect(r.postedAt.toUtc(), DateTime.utc(2026, 12));
  });

  test('baris lapak_news → LapakNews, foto sesuai posisi', () {
    final n = LapakNews.fromRow({
      'id': 'n1',
      'lapak_id': 'l1',
      'title': 'Stok baru',
      'body': 'isi',
      'created_at': '2026-12-01T00:00:00+00:00',
      'lapak': {'name': 'Toko Uji'},
      'photos': [
        {'path': 'b.jpg', 'position': 1},
        {'path': 'a.jpg', 'position': 0},
      ],
    });
    expect(n.lapakName, 'Toko Uji');
    expect(n.photoPaths, ['a.jpg', 'b.jpg']);
  });

  test('baris notifications → AppNotification, kabar tersembunyi = tanpa foto',
      () {
    final n = AppNotification.fromNewsRow({
      'id': 'x1',
      'title': 'Stok baru',
      'body': 'isi',
      'lapak_id': 'l1',
      'news_id': 'n1',
      'read': false,
      'created_at': '2026-12-01T00:00:00+00:00',
      'news': null,
    });
    expect(n.unread, isTrue);
    expect(n.newsId, 'n1');
    expect(n.thumbPath, isNull);
  });
}
