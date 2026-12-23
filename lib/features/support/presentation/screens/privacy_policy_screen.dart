import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/screen_header.dart';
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
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          const ScreenHeader(
            showBack: true,
            title: 'Kebijakan Privasi',
            subtitle: 'Lalang · Cara kami menjaga datamu',
          ),
          Expanded(
            child: SafeArea(top: false, child: InfoLoader(builder: _content)),
          ),
        ],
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
