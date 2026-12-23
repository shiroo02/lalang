import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../lib/core/utils/photo_picker.dart';
import '../lib/features/admin/data/admin_models.dart';
import '../lib/features/admin/data/admin_store.dart';

void main() {
  test('baris kategori & informasi → label tampilan', () {
    final c = CategoryItem.fromRow({
      'id': 'c1',
      'name': 'Kopi',
      'grp': 'umkm',
      'active': false,
      'sort_order': 2,
      'icon_path': null,
    });
    final i = InfoItem.fromRow({
      'id': 'i1',
      'title': 'Panduan',
      'kind': 'panduan',
      'audience': 'mitra',
      'body': '',
      'published': true,
    });
    expect(c.group, 'UMKM');
    // Label harus ada di pilihan dropdown, kalau tidak layar edit galat.
    expect(AdminStore.categoryGroups, contains(c.group));
    expect(AdminStore.infoTypes, contains(i.type));
    expect(AdminStore.audiences, contains(i.audience));

    final store = AdminStore(categories: [c], infos: [i]);
    expect(store.activeCategoryCount, 0);
    expect(store.publishedCount, 1);
    expect(store.draftCount, 0);
  });

  test('nama kategori kosong / terlalu panjang ditolak sebelum dikirim',
      () async {
    final store = AdminStore();
    expect(await store.addCategory('  ', 'UMKM'), isNotNull);
    expect(await store.editCategory('c1', 'x' * 41, 'UMKM'), isNotNull);
  });

  test('ikon terburuk (derau acak) tetap di bawah 256 KB', () {
    final rng = Random(1);
    final noisy = img.Image(width: 600, height: 600, numChannels: 4);
    for (final p in noisy) {
      p.setRgba(rng.nextInt(256), rng.nextInt(256), rng.nextInt(256),
          rng.nextInt(256));
    }
    final png = iconToPng(img.encodePng(noisy));
    expect(png.length, lessThan(256 * 1024));
    expect(img.decodePng(png)!.width, 192);
    expect(img.decodePng(png)!.numChannels, 4);
  });

  test('berkas bukan gambar ditolak', () {
    expect(() => iconToPng(Uint8List.fromList([1, 2, 3])),
        throwsFormatException);
  });
}
