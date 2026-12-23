import 'package:flutter_test/flutter_test.dart';

import '../lib/features/admin/data/admin_models.dart';
import '../lib/features/admin/data/admin_store.dart';

void main() {
  AdminUser user(String id, String role, [String status = 'active']) =>
      AdminUser.fromRow({
        'id': id,
        'full_name': 'Dimas Putra', // nama kembar disengaja
        'email': '$id@contoh.id',
        'role': role,
        'status': status,
        'restriction_reason': status == 'restricted' ? 'spam' : null,
      });

  final store = AdminStore(
    users: [
      user('u1', 'mitra'),
      user('u2', 'mitra'),
      user('u3', 'customer', 'restricted'),
    ],
    submissions: [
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
    ],
  );

  test('lapak dicocokkan lewat id pemilik, bukan nama', () {
    expect(store.lapaksOf(store.users[0]).single.id, 'l1');
    expect(store.lapaksOf(store.users[1]), isEmpty);
  });

  test('hitungan akun', () {
    expect(store.totalMitra, 2);
    expect(store.totalCustomers, 1);
    expect(store.restrictedCount, 1);
    expect(store.activeCount + store.restrictedCount, store.totalUsers);
    expect(store.users.last.restrictionReason, 'spam');
  });
}
