import 'package:file_saver/src/messages.g.dart';
import 'package:file_saver/src/platform_handler/platform_handler_all.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/core/backend/remote_profile.dart';
import '../lib/core/session/profile_store.dart';
import '../lib/core/session/session_store.dart';
import '../lib/features/admin/data/admin_store.dart';
import '../lib/features/admin/presentation/admin_shell.dart';
import '../lib/features/admin/presentation/screens/admin_category_screen.dart';
import '../lib/features/admin/presentation/screens/admin_export_screen.dart';
import '../lib/features/admin/presentation/screens/admin_info_screen.dart';
import '../lib/features/admin/presentation/screens/admin_moderation_screen.dart';
import '../lib/features/admin/presentation/screens/admin_users_screen.dart';
import '../lib/features/admin/presentation/screens/admin_verification_screen.dart';
import 'admin_fixture.dart';
import 'customer_fixture.dart';

/// Dialog simpan tiruan; [path] null = pengguna membatalkan.
class _FakeSaver extends FileSaverHostApi {
  final requests = <SaveRequest>[];
  String? path;

  @override
  Future<String?> saveAs(SaveRequest request) async {
    requests.add(request);
    return path;
  }
}

void main() {
  setUpAll(() async {
    await loadRoboto();
    await startFakeServer();
    ProfileStore.instance.applyRemote(const RemoteProfile(
      id: 'a1',
      role: 'admin',
      status: 'active',
      fullName: 'Andi Nurul',
      email: 'admin@contoh.id',
    ));
  });

  setUp(() {
    SessionStore.instance.signIn(admin: true);
    AdminStore.instance = fixtureStore();
    fakeStorageFails = false;
  });

  final store = fixtureStore();
  final submissions = store.allSubmissions;
  Widget shell(int i) => AdminShell(initialIndex: i);

  // Nama → (layar, teks saat berisi, teks saat kosong).
  final screens = <String, (Widget, String, String?)>{
    'Beranda': (shell(0), 'Aktivitas terakhir', 'Belum ada aktivitas.'),
    'Verifikasi': (shell(1), 'Lihat detail', 'Tidak ada pengajuan'),
    'Pengguna': (shell(2), 'Menampilkan 2 dari', 'Tidak ada akun'),
    'Moderasi': (shell(3), 'Tinjau laporan', 'Semua laporan sudah'),
    'Lainnya': (shell(4), 'Keluar', null),
    'Informasi': (
      const AdminInfoScreen(),
      'Aturan layanan Lalang',
      'Tidak ada informasi'
    ),
    'Kategori': (
      const AdminCategoryScreen(),
      'Servis Elektronik',
      'Belum ada kategori.'
    ),
    'Ekspor': (const AdminExportScreen(), 'Ekspor PDF', null),
    for (final s in submissions)
      'Detail pengajuan ${s.status.name}': (
        SubmissionDetailScreen(submission: s),
        s.status.name == 'pending' ? 'Setujui lapak' : 'Keputusan:',
        null
      ),
    'Detail laporan': (
      ReportDetailScreen(report: store.allReports.first),
      'Sembunyikan konten',
      null
    ),
    'Detail akun mitra': (
      UserDetailScreen(user: store.users.first),
      'Lapak milik akun',
      null
    ),
    'Detail akun dibatasi': (
      UserDetailScreen(user: store.users.last),
      'Pulihkan Akses',
      null
    ),
    'Informasi baru': (const InfoEditorScreen(), 'Terbitkan', null),
    'Edit informasi': (
      InfoEditorScreen(item: store.infos.first),
      'Simpan draf',
      null
    ),
    'Tambah kategori': (const CategoryEditorScreen(), 'Ikon bisa diganti', null),
    'Edit kategori': (
      CategoryEditorScreen(category: store.categories.first),
      'Ganti ikon',
      null
    ),
  };

  for (final MapEntry(key: name, value: (screen, text, emptyText))
      in screens.entries) {
    testWidgets('$name muat di HP kecil dengan teks besar', (tester) async {
      await expectFitsSmallPhone(tester, screen, text);
    });
    if (emptyText != null) {
      testWidgets('$name kosong', (tester) async {
        AdminStore.instance = AdminStore(loaded: true);
        await expectFitsSmallPhone(tester, screen, emptyText);
      });
    }
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: screen));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  }

  testWidgets('Sesi bukan admin tidak melihat area admin', (tester) async {
    SessionStore.instance.signIn();
    await open(tester, shell(0));
    expect(find.text('Dashboard'), findsNothing);
    expect(find.text('Verifikasi'), findsNothing);
    await close(tester);
  });

  testWidgets('Data belum termuat: tetap bisa keluar', (tester) async {
    AdminStore.instance = AdminStore();
    await open(tester, shell(0));
    expect(find.text('Memuat data...'), findsOneWidget);
    await tap(tester, 'Lainnya');
    expect(find.text('Keluar'), findsOneWidget);
    expect(find.text('Ekspor data'), findsNothing);
    await close(tester);
  });

  testWidgets('Antrean di Beranda membuka detail; setuju menutupnya',
      (tester) async {
    await open(tester, shell(0));
    await tap(tester, submissions.first.name);
    expect(find.text('Detail pengajuan'), findsOneWidget);

    await tap(tester, 'Setujui lapak');
    await tap(tester, 'Ya, Setujui');
    expect(find.text('Detail pengajuan'), findsNothing);
    expect(find.textContaining('disetujui'), findsWidgets);
    await close(tester);
  });

  testWidgets('Menolak dan menyembunyikan wajib beralasan', (tester) async {
    await open(tester, SubmissionDetailScreen(submission: submissions.first));
    await tap(tester, 'Tolak pengajuan');
    expect(find.text('Tulis alasan penolakan terlebih dahulu'), findsOneWidget);
    expect(find.text('Tolak Pengajuan Ini?'), findsNothing);
    await close(tester);

    await open(tester, ReportDetailScreen(report: store.allReports.first));
    await tap(tester, 'Sembunyikan konten');
    expect(find.text('Sembunyikan Konten?'), findsNothing);
    await close(tester);
  });

  testWidgets('Hapus akun: ketik HAPUS, lalu foto gagal bisa dicoba lagi',
      (tester) async {
    await open(tester, shell(2));
    await tap(tester, 'Fajar');
    await tap(tester, 'Hapus Akun Permanen');
    expect(find.text('Hapus Akun Permanen?'), findsNothing); // tanpa alasan

    await tester.enterText(find.byType(TextField).last, 'akun palsu');
    await tap(tester, 'Hapus Akun Permanen');
    await tap(tester, 'Hapus Permanen');
    expect(find.text('Hapus Akun Permanen?'), findsOneWidget); // tombol mati

    fakeStorageFails = true;
    await tester.enterText(find.byType(TextField).last, 'hapus');
    await tester.pump();
    await tap(tester, 'Hapus Permanen');
    expect(find.text('Detail akun'), findsNothing);
    expect(find.text('Foto belum terhapus'), findsOneWidget);

    fakeStorageFails = false;
    await tap(tester, 'Coba Lagi');
    expect(find.text('Foto belum terhapus'), findsNothing);
    await close(tester);
  });

  testWidgets('Riwayat tren memilih minggu', (tester) async {
    await open(tester, shell(0));
    await tap(tester, 'Riwayat ›');
    await tap(tester, '3 minggu lalu');
    expect(find.text('3 minggu lalu'), findsOneWidget);
    expect(find.textContaining('Riwayat pengajuan'), findsNothing);
    await close(tester);
  });

  testWidgets('Ekspor: berkas dibuat dulu, lalu disimpan atau dibagikan',
      (tester) async {
    final saver = _FakeSaver();
    PlatformHandlerAll.hostApiOverride = saver;
    addTearDown(() => PlatformHandlerAll.hostApiOverride = null);
    fakeShare.shared.clear();

    await open(tester, const AdminExportScreen());
    expect(find.text('Simpan ke HP'), findsNothing);
    await tap(tester, 'Excel (.xlsx)');
    await tester.tap(find.textContaining('Ekspor Excel'));
    await settle(tester);
    expect(find.text('File siap'), findsOneWidget);
    expect(saver.requests, isEmpty); // menunggu pilihan pengguna
    expect(fakeShare.shared, isEmpty);

    await tap(tester, 'Simpan ke HP'); // dibatalkan
    expect(find.text('Berkas tersimpan'), findsNothing);

    saver.path = 'content://unduhan/1';
    await tap(tester, 'Simpan ke HP');
    expect(find.text('Berkas tersimpan'), findsOneWidget);
    final saved = saver.requests.last;
    expect(saved.name, matches(r'^lalang_rekap_\d{8}_\d{4}$'));
    expect(saved.fileExtension, '.xlsx');

    await tap(tester, 'Bagikan');
    final shared = fakeShare.shared.single;
    expect(shared.fileNameOverrides, ['${saved.name}.xlsx']);
    expect(await shared.files!.single.readAsBytes(), saved.bytes);

    // Pilihan berubah: berkas lama tidak boleh ikut tersimpan.
    await tap(tester, '4 minggu');
    expect(find.text('File siap'), findsNothing);
    await close(tester);
  });
}
