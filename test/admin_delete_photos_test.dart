import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../lib/core/backend/auth_service.dart';
import '../lib/features/admin/data/admin_repository.dart';

void main() {
  /// Storage tiruan: [files] berisi "bucket/uid/folder/berkas".
  SupabaseStorageClient storage(Set<String> files, {bool allowed = true}) {
    Map<String, dynamic> object(String name) => {'name': name, 'id': null};
    return SupabaseStorageClient(
      'http://uji/storage/v1',
      const {},
      httpClient: MockClient((req) async {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        final bucket = req.url.pathSegments.last;
        final Iterable<String> names;
        if (req.method == 'DELETE') {
          final paths = (body['prefixes'] as List).cast<String>();
          names = allowed
              ? [for (final p in paths) if (files.remove('$bucket/$p')) p]
              : const [];
        } else {
          final prefix = '$bucket/${body['prefix']}/';
          names = {
            for (final f in files)
              if (f.startsWith(prefix)) f.substring(prefix.length).split('/')[0],
          };
        }
        return http.Response(jsonEncode([for (final n in names) object(n)]), 200,
            headers: {'content-type': 'application/json'}, request: req);
      }),
    );
  }

  test('hanya foto milik akun itu yang dihapus, di kedua bucket', () async {
    final files = {
      'lapak-photos/u1/l1/a.jpg',
      'lapak-photos/u1/l1/b.jpg',
      'lapak-photos/u1/l2/c.jpg',
      'lapak-photos/u2/l3/d.jpg',
      'news-photos/u1/n1/e.jpg',
    };
    await AdminRepository.deleteUserPhotos('u1', storage: storage(files));
    expect(files, {'lapak-photos/u2/l3/d.jpg'});
  });

  test('ditolak server: galat, bukan berputar atau dianggap berhasil', () async {
    final files = {'news-photos/u1/n1/e.jpg'};
    await expectLater(
      AdminRepository.deleteUserPhotos('u1',
          storage: storage(files, allowed: false)),
      throwsA(isA<AuthFailure>()),
    );
    expect(files, hasLength(1));
  });

  test('id kosong ditolak', () {
    expect(AdminRepository.deleteUserPhotos('', storage: storage({})),
        throwsArgumentError);
  });
}
