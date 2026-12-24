import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/features/admin/data/admin_models.dart';
import '../lib/features/support/data/support_content.dart';
import '../lib/features/support/presentation/screens/guide_screen.dart';
import '../lib/features/support/presentation/screens/help_center_screen.dart';
import '../lib/features/support/presentation/screens/privacy_policy_screen.dart';

void main() {
  InfoItem item(String type) => InfoItem(
        id: type,
        title: 'Judul $type',
        type: type,
        audience: 'Semua',
        body: 'Isi $type',
        published: true,
      );

  test('isi server menggantikan cadangan, per jenis', () {
    final items = [item('Kebijakan')];
    expect(SupportContent.privacyFrom(items).single.title, 'Judul Kebijakan');
    // Jenis lain yang kosong tetap memakai cadangannya sendiri.
    expect(SupportContent.faqFrom(items), SupportContent.faq);
    expect(SupportContent.guideFrom(items, mitra: true),
        SupportContent.mitraGuide);
    expect(SupportContent.guideFrom(items, mitra: false),
        SupportContent.customerGuide);
    expect(SupportContent.faqFrom([item('Bantuan')]).single.items.single.answer,
        'Isi Bantuan');
  });

  test('entri bawaan "Pusat Bantuan" tidak menggantikan daftar pertanyaan', () {
    const seed = InfoItem(
      id: 's',
      title: 'Pusat Bantuan',
      type: 'Bantuan',
      audience: 'Semua',
      body: 'Pertanyaan umum dan kontak admin Lalang.', // 006_data_awal.sql
      published: true,
    );
    expect(SupportContent.faqFrom([seed]), SupportContent.faq);
    expect(SupportContent.faqFrom([seed, item('Bantuan')]).single.items,
        hasLength(1));
  });

  // Tanpa Supabase, pemuatan gagal: layar harus tetap berisi teks cadangan.
  for (final (screen, text) in [
    (const GuideScreen(), SupportContent.customerGuide.first.title),
    (const PrivacyPolicyScreen(), '1. ${SupportContent.privacy.first.title}'),
    (const HelpCenterScreen(), SupportContent.faq.first.items.first.question),
  ]) {
    testWidgets('${screen.runtimeType} memakai cadangan saat gagal',
        (tester) async {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text(text), findsOneWidget);
    });
  }
}
