import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../lib/core/backend/auth_service.dart';
import '../lib/core/backend/remote_profile.dart';
import '../lib/features/auth/auth_resolver.dart';

void main() {
  group('Tujuan setelah masuk mengikuti peran server', () {
    test('admin, mitra, dan pelanggan', () {
      expect(AuthResolver.destinationFor('admin'), AuthDestination.admin);
      expect(AuthResolver.destinationFor('mitra'), AuthDestination.provider);
      expect(AuthResolver.destinationFor('customer'), AuthDestination.customer);
    });

    test('peran tak dikenal / berbeda huruf menjadi pelanggan, bukan admin', () {
      for (final role in ['', 'ADMIN', 'Admin', 'superadmin', 'root', ' admin']) {
        expect(
          AuthResolver.destinationFor(role),
          AuthDestination.customer,
          reason: 'role "$role"',
        );
      }
    });
  });

  group('RemoteProfile', () {
    test('membaca baris profil dari server', () {
      final p = RemoteProfile.fromRow({
        'id': 'abc',
        'role': 'mitra',
        'status': 'restricted',
        'full_name': 'Ranif Selamat',
        'email': 'ranif@email.com',
        'whatsapp': '0812',
        'address': null,
        'default_lat': -6.9,
        'default_lon': 107,
        'restriction_reason': 'spam',
      });
      expect(p.role, 'mitra');
      expect(p.isRestricted, isTrue);
      expect(p.defaultLat, -6.9);
      expect(p.defaultLon, 107.0);
      expect(p.address, isNull);
    });

    test('nilai kosong memakai bawaan yang paling aman', () {
      final p = RemoteProfile.fromRow({'id': 'x'});
      expect(p.role, 'customer');
      expect(p.isRestricted, isFalse);
    });
  });

  group('Pesan kesalahan ramah', () {
    test('kredensial salah', () {
      expect(
        AuthService.messageFor(AuthException('Invalid login credentials')),
        'Email atau kata sandi salah.',
      );
    });

    test('email sudah terdaftar & belum dikonfirmasi', () {
      expect(
        AuthService.messageFor(AuthException('User already registered')),
        contains('sudah terdaftar'),
      );
      expect(
        AuthService.messageFor(AuthException('Email not confirmed')),
        contains('konfirmasi'),
      );
    });

    test('ditolak RLS vs pesan RAISE EXCEPTION', () {
      expect(
        AuthService.messageFor(const PostgrestException(
          message: 'new row violates row-level security policy for table "x"',
          code: '42501',
        )),
        'Akunmu tidak bisa melakukan tindakan ini.',
      );
      expect(
        AuthService.messageFor(
            const PostgrestException(message: 'Akses ditolak', code: '42501')),
        'Akses ditolak',
      );
    });

    test('masalah jaringan', () {
      expect(
        AuthService.messageFor(Exception('SocketException: Failed host lookup')),
        contains('koneksi internet'),
      );
    });
  });
}
