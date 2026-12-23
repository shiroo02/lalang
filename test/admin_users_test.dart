import 'package:flutter_test/flutter_test.dart';

import '../lib/features/admin/data/admin_models.dart';
import '../lib/features/admin/data/admin_store.dart';

void main() {
  final store = AdminStore(submissions: [
    LapakSubmission(
      id: 'l1',
      code: 'LP-0001',
      ownerId: 'u1',
      name: 'Servis Dimas',
      ownerName: 'Dimas Putra',
      categoryLabel: 'Servis',
      typeLabel: 'Jasa',
      isRoaming: true,
      whatsapp: '0812',
      address: '-',
      submittedAt: DateTime(2026, 11, 20),
    ),
  ]);

  test('hapus akun mitra: akun & lapaknya hilang, jumlah ikut berkurang', () {
    final target = store.users.firstWhere((u) => u.name == 'Dimas Putra');
    final users = store.users.length;
    final mitra = store.totalMitra;
    final total = store.totalUsers;
    final lapak = store.totalLapak;
    final lapakDimas = store.lapaksOf(target).length;
    expect(lapakDimas, greaterThan(0));

    expect(store.deleteUser(target.id), isTrue);

    expect(store.users.length, users - 1);
    expect(store.users.any((u) => u.id == target.id), isFalse);
    expect(store.totalMitra, mitra - 1);
    expect(store.totalUsers, total - 1);
    expect(store.totalLapak, lapak - lapakDimas);
    expect(store.activity.first.text, contains('dihapus permanen'));
  });

  test('hapus akun pelanggan yang dibatasi mengurangi hitungan dibatasi', () {
    final target = store.users.firstWhere((u) => u.restricted);
    final restricted = store.restrictedCount;
    final customers = store.totalCustomers;

    expect(store.deleteUser(target.id), isTrue);
    expect(store.restrictedCount, restricted - 1);
    expect(store.totalCustomers, customers - 1);
  });

  test('menghapus id yang tidak ada tidak mengubah apa pun', () {
    final total = store.totalUsers;
    expect(store.deleteUser('tidak-ada'), isFalse);
    expect(store.totalUsers, total);
  });

  test('jumlah pengguna aktif + dibatasi selalu sama dengan total', () {
    expect(store.activeCount + store.restrictedCount, store.totalUsers);
    final u = store.users.firstWhere((x) => !x.restricted);
    store.setRestricted(u.id, restricted: true, reason: 'uji');
    expect(store.activeCount + store.restrictedCount, store.totalUsers);
    expect(store.users.firstWhere((x) => x.id == u.id).kind,
        isIn([AccountKind.customer, AccountKind.mitra]));
  });
}
