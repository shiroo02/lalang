import 'package:flutter_test/flutter_test.dart';

import '../lib/features/admin/data/admin_models.dart';
import '../lib/features/admin/data/admin_store.dart';

void main() {
  Map<String, dynamic> row(String kind, {String status = 'open'}) => {
        'id': 'r-$kind-$status',
        'seq': 7,
        'kind': kind,
        'reason': 'Spam atau iklan',
        'note': '  ',
        'status': status,
        'decision_note': null,
        'created_at': '2026-12-02T00:00:00+00:00',
        'news': kind != 'news'
            ? null
            : {
                'title': 'Promo',
                'body': 'isi',
                'hidden': false,
                'created_at': '2026-12-01T00:00:00+00:00',
                'lapak': {'name': 'Toko Uji'},
              },
        'review': kind != 'review'
            ? null
            : {
                'author_name': 'Budi',
                'rating': 2,
                'body': null,
                'hidden': true,
                'created_at': '2026-12-01T00:00:00+00:00',
                'lapak': {'name': 'Toko Uji'},
              },
      };

  test('baris laporan kabar & ulasan → laporan', () {
    final news = ContentReport.fromRow(row('news'));
    expect(news.code, 'RP-007');
    expect(news.targetName, 'Toko Uji');
    expect(news.contentTitle, 'Promo');
    expect(news.reasonQuote, contains('Tidak ada keterangan'));

    final review = ContentReport.fromRow(row('review'));
    expect(review.contentTitle, 'Budi · 2/5');
    expect(review.contentBody, isEmpty);
    expect(review.contentHidden, isTrue);
  });

  test('antrean hanya memuat laporan terbuka, bisa disaring per jenis', () {
    final store = AdminStore(reports: [
      ContentReport.fromRow(row('news')),
      ContentReport.fromRow(row('review')),
      ContentReport.fromRow(row('review', status: 'kept')),
    ]);
    expect(store.openReports().length, 2);
    expect(store.openReports(kind: ReportKind.review).length, 1);
    expect(store.allReports.length, 3);
  });

}
