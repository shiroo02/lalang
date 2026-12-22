import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../lib/core/backend/auth_service.dart';
import '../lib/core/backend/remote_profile.dart';
import '../lib/features/auth/auth_resolver.dart';
import '../lib/features/auth/models/user_role.dart';

void main() {
  group('Akun admin (peran dari server) selalu ke dashboard admin', () {
    test('apa pun peran yang dipilih', () {
      for (final chosen in UserRole.values) {
        expect(
          AuthResolver.resolve(serverRole: 'admin', chosenRole: chosen),
          AuthDestination.admin,
        );
      }
    });
  });

  group('Pelanggan & mitra tidak pernah ke admin', () {
    test('peran yang cocok → ke peran itu', () {
      expect(
        AuthResolver.resolve(serverRole: 'customer', chosenRole: UserRole.customer),
        AuthDestination.customer,
      );
      expect(
        AuthResolver.resolve(serverRole: 'mitra', chosenRole: UserRole.provider),
        AuthDestination.provider,
      );
    });

    test('salah pilih peran → ditolak (bukan admin)', () {
      expect(
        AuthResolver.resolve(serverRole: 'customer', chosenRole: UserRole.provider),
        AuthDestination.roleMismatch,
      );
      expect(
        AuthResolver.resolve(serverRole: 'mitra', chosenRole: UserRole.customer),
        AuthDestination.roleMismatch,
      );
    });

    test('peran tak dikenal / berbeda huruf tidak pernah jadi admin', () {
      for (final role in ['', 'ADMIN', 'Admin', 'superadmin', 'root', ' admin']) {
        for (final chosen in UserRole.values) {
          expect(
            AuthResolver.resolve(serverRole: role, chosenRole: chosen),
            isNot(AuthDestination.admin),
            reason: 'role "$role"',
          );
        }
        expect(
          AuthResolver.destinationFor(role),
          isNot(AuthDestination.admin),
          reason: 'pemulihan sesi role "$role"',
        );
      }
    });
  });

  group('Pemulihan sesi mengikuti peran server', () {
    test('admin, mitra, pelanggan, dan peran tak dikenal', () {
      expect(AuthResolver.destinationFor('admin'), AuthDestination.admin);
      expect(AuthResolver.destinationFor('mitra'), AuthDestination.provider);
      expect(AuthResolver.destinationFor('customer'), AuthDestination.customer);
      expect(AuthResolver.destinationFor('aneh'), AuthDestination.customer);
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
