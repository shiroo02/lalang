import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import '../lib/core/session/session_store.dart';
import '../lib/core/widgets/confirm_dialog.dart';
import '../lib/core/widgets/primary_button.dart';
import '../lib/core/widgets/share_sheet.dart';
import '../lib/features/account/presentation/screens/change_password_screen.dart';
import '../lib/features/account/presentation/screens/edit_profile_screen.dart';
import '../lib/features/admin/data/admin_models.dart' show ReportKind;
import '../lib/features/auth/models/user_role.dart';
import '../lib/features/customer/models/umkm.dart';
import '../lib/features/customer/presentation/screens/customer_shell.dart';
import '../lib/features/customer/presentation/screens/my_reviews_screen.dart';
import '../lib/features/customer/presentation/screens/notifications_screen.dart';
import '../lib/features/customer/presentation/screens/shared_lapak_screen.dart';
import '../lib/features/customer/presentation/widgets/atur_lokasi_sheet.dart';
import '../lib/features/customer/presentation/widgets/location_off_view.dart';
import '../lib/features/customer/presentation/widgets/login_required_sheet.dart';
import '../lib/features/customer/presentation/widgets/report_sheet.dart';
import '../lib/features/customer/presentation/widgets/review_sheet.dart';
import '../lib/features/mitra/presentation/screens/pick_location_screen.dart';
import '../lib/features/news/models/lapak_news.dart';
import '../lib/features/news/presentation/screens/news_detail_screen.dart';
import '../lib/features/news/presentation/widgets/news_mute_sheet.dart';
import '../lib/features/support/presentation/screens/guide_screen.dart';
import '../lib/features/support/presentation/screens/help_center_screen.dart';
import '../lib/features/support/presentation/screens/privacy_policy_screen.dart';
import '../lib/features/support/presentation/screens/terms_screen.dart';
import 'customer_fixture.dart';

void main() {
  late List<Umkm> lapaks;

  setUpAll(() async {
    await loadRoboto();
    (lapaks, _) = await startFakeServer();
    await signInFakeCustomer();
  });

  LapakNews news(List<String> photos) => LapakNews(
        id: 'n1',
        umkmId: 'l3',
        lapakName: 'Kopi & Kue Pesisir',
        title: 'Promo Kopi Susu Gula Aren & Kue Hangat Sore Ini!',
        body: 'Khusus hari ini mulai pukul 15.00 sampai 18.00 WITA.',
        publishedAt: DateTime(2026, 12),
        photoPaths: photos,
      );

  void report(BuildContext context) => ReportSheet.show(
        context,
        kind: ReportKind.review,
        targetName: 'Kopi & Kue Pesisir',
        targetId: 'r1',
      );

  final screens = <String, (Widget Function(), String)>{
    'Tersimpan': (() => const CustomerShell(initialIndex: 2), 'Arahkan Rute'),
    'Notifikasi': (() => const NotificationsScreen(), 'Sebelumnya'),
    'Akun': (() => const CustomerShell(initialIndex: 3), 'Keluar'),
    'Ulasan Saya': (() => const MyReviewsScreen(), '1 ulasan'),
    'Edit Profil': (
      () => const EditProfileScreen(role: UserRole.customer),
      'Simpan Perubahan'
    ),
    'Ubah Kata Sandi': (
      () => const ChangePasswordScreen(),
      'Konfirmasi Kata Sandi Baru'
    ),
    'Kabar tanpa foto': (() => NewsDetailScreen(news: news([])), 'Lihat Lapak'),
    'Kabar dengan foto': (
      () => NewsDetailScreen(news: news(['a.jpg', 'b.jpg'])),
      '1 / 2 foto'
    ),
    'Lapak dibagikan sudah hilang': (
      () => const SharedLapakScreen(lapakId: 'x'),
      'Lapak ini sudah tidak tersedia.'
    ),
    'Pusat Bantuan': (() => const HelpCenterScreen(), 'Masih butuh bantuan?'),
    'Panduan': (() => const GuideScreen(), 'Masih bingung?'),
    'Kebijakan Privasi': (() => const PrivacyPolicyScreen(), 'Ada pertanyaan?'),
    'Ketentuan Layanan': (() => const TermsScreen(), 'Ada pertanyaan?'),
    'Lokasi mati': (
      () => Scaffold(
            body: SingleChildScrollView(
              child: LocationOffView(
                errorMessage: 'Izin lokasi ditolak.',
                onActivateGps: () {},
                onManualPoint: () {},
              ),
            ),
          ),
      'Atur Titik Lokasi Manual di Peta'
    ),
    'Atur lokasi': (
      () => const OpenOnStart(AturLokasiSheet.show),
      'Pilih Titik di Peta'
    ),
    'Pilih titik di peta': (
      () => const PickLocationScreen(
            subject: 'pencarian',
            initial: LatLng(-2.85, 118.8),
          ),
      'Pilih Titik Ini'
    ),
    'Login diperlukan': (
      () => OpenOnStart((c) => LoginRequiredSheet.show(
            c,
            title: 'Masuk untuk melaporkan',
            message: 'Masuk atau daftar untuk melanjutkan.',
          )),
      'Nanti saja'
    ),
    'Tulis ulasan': (
      () => OpenOnStart((c) => ReviewSheet.show(c, umkm: lapaks[2])),
      'Kirim Ulasan'
    ),
    'Laporkan': (() => OpenOnStart(report), 'Kirim Laporan'),
    'Atur kabar': (
      () => OpenOnStart((c) =>
          NewsMuteSheet.show(c, umkmId: 'l3', lapakName: 'Kopi & Kue Pesisir')),
      'Simpan Pengaturan'
    ),
    'Bagikan': (
      () => OpenOnStart((c) => ShareSheet.show(
            c,
            title: 'Bagikan',
            message: 'Lihat Kopi & Kue Pesisir di Lalang',
            url: 'https://contoh.id/#/lapak/l3',
          )),
      'Salin tautan'
    ),
    'Dialog konfirmasi': (
      () => OpenOnStart((c) => showConfirmDialog(
            c,
            icon: Icons.logout,
            title: 'Keluar dari Lalang?',
            message: 'Kamu perlu masuk lagi untuk memakai akunmu.',
            confirmLabel: 'Ya, Keluar',
            danger: true,
          )),
      'Ya, Keluar'
    ),
  };

  for (final MapEntry(key: name, value: (build, text)) in screens.entries) {
    testWidgets('$name muat di HP kecil dengan teks besar',
        (tester) => expectFitsSmallPhone(tester, build(), text));
  }

  for (final (tab, text) in [(2, 'Daftar Akun'), (3, 'Halo, Tamu!')]) {
    testWidgets('tamu di tab $tab diajak daftar dan tidak melihat menu akun',
        (tester) async {
      SessionStore.instance.signOut();
      addTearDown(SessionStore.instance.signIn);
      await expectFitsSmallPhone(
          tester, CustomerShell(initialIndex: tab), text);
    });
  }

  testWidgets('ulasan: baru bisa dikirim setelah memilih bintang',
      (tester) async {
    ReviewDraft? draft;
    await tester.pumpWidget(MaterialApp(
      home: OpenOnStart((c) async =>
          draft = await ReviewSheet.show(c, umkm: lapaks[2])),
    ));
    await tester.pumpAndSettle();
    PrimaryButton button() => tester.widget(find.byType(PrimaryButton));
    expect(button().onPressed, isNull);

    await tester.tap(find.byTooltip('4 bintang'));
    await tester.enterText(find.byType(TextField), 'a' * 600);
    await tester.pump();
    expect(find.text('4 dari 5 · Puas'), findsOneWidget);
    expect(find.text('500 / 500'), findsOneWidget);
    button().onPressed!();
    await tester.pumpAndSettle();
    expect((draft!.rating, draft!.text.length), (4, 500));
  });

  testWidgets('laporan: baru bisa dikirim setelah memilih alasan',
      (tester) async {
    await tester.pumpWidget(MaterialApp(home: OpenOnStart(report)));
    await tester.pumpAndSettle();
    PrimaryButton button() => tester.widget(find.byType(PrimaryButton));
    expect(button().onPressed, isNull);
    await tester.tap(find.text('Memuat data pribadi'));
    await tester.pump();
    expect(button().onPressed, isNotNull);
  });
}
