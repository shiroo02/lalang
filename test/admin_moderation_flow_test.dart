import 'package:flutter_test/flutter_test.dart';

import '../lib/features/admin/data/admin_models.dart';
import '../lib/features/admin/data/admin_store.dart';
import '../lib/features/news/data/news_store.dart';
import '../lib/features/news/models/lapak_news.dart';

void main() {
  final store = AdminStore.instance;

  bool report(String key, {String? note, String? newsId}) =>
      store.submitReport(
        kind: newsId == null ? ReportKind.review : ReportKind.news,
        targetName: 'Toko Uji',
        reasonTitle: 'Spam atau iklan',
        reasonNote: note,
        contentTitle: 'Konten uji',
        contentBody: 'isi konten uji',
        publishedAt: DateTime(2026, 11, 22),
        dedupeKey: key,
        newsId: newsId,
      );

  group('Laporan dari pelanggan', () {
    test('masuk ke antrean moderasi sebagai laporan terbuka', () {
      final before = store.openCount();
      expect(report('review:uji-1', note: '  '), isTrue);
      expect(store.openCount(), before + 1);

      final r = store.openReports().first;
      expect(r.targetName, 'Toko Uji');
      expect(r.status, ReportStatus.open);
      expect(r.reasonQuote, contains('Tidak ada keterangan'));
      expect(r.id, startsWith('RP-'));
    });

    test('konten yang sama tidak bisa dilaporkan dua kali', () {
      expect(report('review:uji-2'), isTrue);
      final count = store.openCount();
      expect(report('review:uji-2'), isFalse);
      expect(store.openCount(), count);
    });

    test('ID laporan unik', () {
      report('review:uji-3');
      report('review:uji-4');
      final ids = [for (final r in store.allReports) r.id];
      expect(ids.toSet().length, ids.length);
    });

    test('menyembunyikan laporan kabar ikut menyembunyikan kabarnya', () {
      final news = LapakNews(
        id: 'news_uji',
        umkmId: 'x1',
        lapakName: 'Toko Uji',
        title: 'Kabar uji',
        body: 'isi',
        publishedAt: DateTime(2026, 11, 22),
      );
      NewsStore.instance.publish(news);
      expect(report('news:news_uji', newsId: 'news_uji'), isTrue);
      final r = store.openReports().firstWhere((e) => e.newsId == 'news_uji');

      expect(NewsStore.instance.byId('news_uji'), isNotNull);
      store.resolveReport(r.id, hide: true, note: 'melanggar pedoman');
      expect(NewsStore.instance.byId('news_uji'), isNull);
      expect(NewsStore.instance.forUmkm('x1'), isEmpty);
    });

    test('mempertahankan konten tidak menyembunyikannya', () {
      final news = LapakNews(
        id: 'news_uji2',
        umkmId: 'x2',
        lapakName: 'Toko Uji',
        title: 'Kabar uji 2',
        body: 'isi',
        publishedAt: DateTime(2026, 11, 22),
      );
      NewsStore.instance.publish(news);
      report('news:news_uji2', newsId: 'news_uji2');
      final r = store.openReports().firstWhere((e) => e.newsId == 'news_uji2');

      store.resolveReport(r.id, hide: false);
      expect(NewsStore.instance.byId('news_uji2'), isNotNull);
    });
  });

  group('Hapus informasi', () {
    test('hapus lalu urungkan mengembalikan ke posisi semula', () {
      final titles = [for (final i in store.infos) i.title];
      final target = store.infos[2];

      final removed = store.deleteInfo(target.id)!;
      expect(store.infos.any((i) => i.id == target.id), isFalse);

      store.restoreInfo(removed.$1, removed.$2);
      expect([for (final i in store.infos) i.title], titles);
    });

    test('id tidak dikenal diabaikan; hitungan draf/terbit ikut berubah', () {
      expect(store.deleteInfo('tidak-ada'), isNull);

      final drafts = store.draftCount;
      final draft = store.infos.firstWhere((i) => !i.published);
      final removed = store.deleteInfo(draft.id)!;
      expect(store.draftCount, drafts - 1);
      store.restoreInfo(removed.$1, removed.$2);
      expect(store.draftCount, drafts);
    });
  });
}
