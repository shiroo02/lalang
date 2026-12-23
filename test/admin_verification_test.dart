import 'package:flutter_test/flutter_test.dart';

import '../lib/features/admin/data/admin_models.dart';

void main() {
  Map<String, dynamic> row() => {
        'id': 'u-1',
        'seq': 7,
        'owner_id': 'o-1',
        'name': 'Kopi Tapalang',
        'type': 'roaming',
        'whatsapp': '081234567890',
        'address': null,
        'lat': -2.9,
        'lon': 118.8,
        'is_open': false,
        'status': 'rejected',
        'decision_note': 'Foto buram',
        'decided_at': '2026-12-02T00:00:00+00:00',
        'created_at': '2026-12-01T00:00:00+00:00',
        'owner': {'full_name': 'Rina'},
        'category': {'name': 'Kopi', 'grp': 'umkm'},
        'photos': [
          {'path': 'b', 'position': 1},
          {'path': 'a', 'position': 0},
        ],
      };

  test('baris lapak → pengajuan', () {
    final s = LapakSubmission.fromRow(row());
    expect(s.code, 'LP-0007');
    expect(s.status, SubmissionStatus.rejected);
    expect(s.queueLine, 'UMKM keliling · Rina');
    expect(s.address, 'Tanpa alamat (-2.9, 118.8)');
    expect(s.photoPaths, ['a', 'b']);
    expect(s.sortKey, s.decidedAt);
  });

  test('kategori sudah dihapus & belum diputuskan tidak membuat galat', () {
    final s = LapakSubmission.fromRow(row()
      ..['category'] = null
      ..['status'] = 'pending'
      ..['decided_at'] = null);
    expect(s.categoryLabel, 'Tanpa kategori');
    expect(s.sortKey, s.submittedAt);
  });
}
