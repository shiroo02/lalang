import 'package:flutter_test/flutter_test.dart';

import '../lib/features/customer/data/umkm_mapper.dart';
import '../lib/features/customer/models/business_category.dart';

void main() {
  String fakeUrl(String path) => 'https://x.test/$path';

  final kopi = BusinessCategory.fromDb(id: 'c2', name: 'Kopi', group: 'umkm');

  group('Baris RPC nearby_lapak → Umkm', () {
    final row = <String, dynamic>{
      'id': 'L1',
      'name': 'Kopi Street',
      'category_id': 'c2',
      'category_name': 'Kopi',
      'grp': 'umkm',
      'type': 'fixed',
      'description': 'Kopi sore',
      'whatsapp': '0812 3456 7890',
      'price_min': 10000,
      'price_max': 25000,
      'address': ' Jl. Contoh No. 1 ',
      'lat': -6.89,
      'lon': 107.61,
      'is_open': true,
      'distance_m': 432.6,
      'review_count': 3,
      'avg_rating': 4.5,
      'rating_score': 4.2,
      'cover_path': 'u/l/a.jpg',
      'approved_at': '2026-11-20T03:00:00Z',
    };

    test('memetakan kolom dengan benar', () {
      final u = UmkmMapper.fromNearbyRow(row, category: kopi, photoUrl: fakeUrl);
      expect(u.id, 'L1');
      expect(u.tagline, 'Kopi');
      expect(u.category.id, 'c2');
      expect(u.distanceMeters, 433);
      expect(u.rating, 4.5);
      expect(u.reviewCount, 3);
      expect(u.statusLabel, 'Buka');
      expect(u.photoUrls, ['https://x.test/u/l/a.jpg']);
      expect(u.waNumber, '6281234567890');
      expect(u.address, 'Jl. Contoh No. 1');
      expect(u.priceMin, 10000);
      expect(u.latitude, closeTo(-6.89, 1e-9));
      expect(u.approvedAt, isNotNull);
    });

    test('tanpa foto / tutup / alamat kosong', () {
      final u = UmkmMapper.fromNearbyRow(
        {...row, 'cover_path': null, 'is_open': false, 'address': '  ', 'description': ''},
        category: kopi,
        photoUrl: fakeUrl,
      );
      expect(u.photoUrls, isEmpty);
      expect(u.statusLabel, 'Tutup');
      expect(u.address, isNull);
      expect(u.description, isNull);
    });
  });

  group('Baris lapak lengkap → Umkm (detail)', () {
    final row = <String, dynamic>{
      'id': 'L2',
      'name': 'Laundry Cerah',
      'is_open': false,
      'whatsapp': '6281234',
      'lat': 1.0,
      'lon': 2.0,
      'hours': [
        {'day': 1, 'active': true, 'open_time': '08:00:00', 'close_time': '17:00:00'},
      ],
      'photos': [
        {'path': 'b.jpg', 'position': 1},
        {'path': 'a.jpg', 'position': 0},
      ],
    };

    test('foto berurutan, jam buka 7 hari, rating & jarak', () {
      final u = UmkmMapper.fromLapakRow(
        row,
        category: BusinessCategory.fromDb(id: 'c3', name: 'Laundry', group: 'jasa'),
        rating: {'avg_rating': 4.0, 'review_count': 2},
        distanceMeters: 1234.4,
        photoUrl: fakeUrl,
      );
      expect(u.photoUrls, ['https://x.test/a.jpg', 'https://x.test/b.jpg']);
      expect(u.hours.length, 7);
      expect(u.hours.first.day, 'Senin');
      expect(u.hours[1].hours, 'Libur'); // hari tanpa baris = libur
      expect(u.rating, 4.0);
      expect(u.reviewCount, 2);
      expect(u.distanceMeters, 1234);
      expect(u.waNumber, '6281234');
    });
  });

  group('Kategori', () {
    test('kelompok database → kelompok tampilan', () {
      expect(BusinessCategory.fromDb(id: '1', name: 'Sembako', group: 'toko').group,
          CategoryGroup.umkm);
      expect(BusinessCategory.fromDb(id: '2', name: 'Kopi', group: 'umkm').dbGroup, 'umkm');
      expect(BusinessCategory.fromDb(id: '3', name: 'Laundry', group: 'jasa').group,
          CategoryGroup.jasa);
    });

    test('ikon dipilih dari kata kunci nama, lalu dari kelompok', () {
      expect(BusinessCategory.iconFor('Kopi Susu', 'umkm'), BusinessCategory.iconFor('kopi', 'jasa'));
      expect(BusinessCategory.iconFor('Sol Sepatu', 'jasa'),
          isNot(BusinessCategory.iconFor('Entah Apa', 'jasa')));
      expect(BusinessCategory.iconFor('Entah Apa', 'toko'),
          BusinessCategory.iconFor('Mini Mart', 'umkm'));
    });
  });
}
