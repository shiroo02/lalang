import 'package:flutter/material.dart';

import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../admin/data/admin_format.dart';
import '../../../admin/data/admin_models.dart' show InfoItem;
import '../../data/support_content.dart';
import '../widgets/info_loader.dart';
import '../widgets/sections_view.dart';

/// Kebijakan Privasi ditampilkan di dalam aplikasi (isi dari admin).
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false, // hero mengisi area status bar
        child: SingleChildScrollView(
          child: Column(
            children: [
              const LalangHero(
                height: 0,
                showBack: true,
                title: Text('Kebijakan Privasi'),
                subtitle: 'Lalang · Cara kami menjaga datamu',
              ),
              ElevatedFormCard(child: InfoLoader(builder: _content)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, List<InfoItem> items) {
    final sections = SupportContent.privacyFrom(items);
    // Tanggal terbit terbaru; tanpa data server memakai tanggal cadangan.
    final dates = [
      for (final i in items)
        if (i.type == 'Kebijakan' && i.publishedAt != null) i.publishedAt!,
    ]..sort();
    final updated = dates.isEmpty
        ? SupportContent.privacyUpdated
        : AdminFormat.long(dates.last);

    return SectionsView(updated: updated, sections: sections);
  }
}
