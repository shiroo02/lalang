import 'package:flutter_test/flutter_test.dart';

import '../lib/features/admin/data/admin_store.dart';

void main() {
  final store = AdminStore.instance;

  test('tambah kategori dengan kelompok lalu hapus', () {
    final before = store.categories.length;

    expect(store.addCategory('Tukang Las', 'Jasa'), isTrue);
    expect(store.categories.length, before + 1);
    expect(store.categories.last.group, 'Jasa');

    final added = store.categories.last;
    final removed = store.deleteCategory(added.id);
    expect(removed, isNotNull);
    expect(removed!.$1.name, 'Tukang Las');
    expect(store.categories.length, before);
  });

  test('urungkan menghapus mengembalikan kategori ke posisi semula', () {
    final target = store.categories[1];
    final names = [for (final c in store.categories) c.name];

    final removed = store.deleteCategory(target.id)!;
    expect(store.categories.any((c) => c.id == target.id), isFalse);

    store.restoreCategory(removed.$1, removed.$2);
    expect([for (final c in store.categories) c.name], names);
  });

  test('menghapus id yang tidak ada tidak mengubah apa pun', () {
    final before = store.categories.length;
    expect(store.deleteCategory('tidak-ada'), isNull);
    expect(store.categories.length, before);
  });

  test('jumlah kategori aktif ikut berubah saat menghapus', () {
    final active = store.activeCategoryCount;
    final target = store.categories.firstWhere((c) => c.active);

    store.deleteCategory(target.id);
    expect(store.activeCategoryCount, active - 1);
  });

  test('nama ganda atau kosong ditolak saat menambah', () {
    expect(store.addCategory('  ', 'UMKM'), isFalse);
    expect(store.addCategory(store.categories.first.name, 'UMKM'), isFalse);
  });
}
