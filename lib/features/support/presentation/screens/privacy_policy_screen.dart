import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../admin/data/admin_format.dart';
import '../../../admin/data/admin_models.dart' show InfoItem;
import '../../data/support_content.dart';
import '../widgets/info_loader.dart';
import 'help_center_screen.dart';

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

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Text(
          'Terakhir diperbarui: $updated',
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < sections.length; i++) ...[
                if (i > 0) const SizedBox(height: 22),
                Text(
                  '${sections.length > 1 ? '${i + 1}. ' : ''}${sections[i].title}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                for (final p in sections[i].paragraphs)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      p,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              const Icon(Icons.headset_mic_outlined, color: AppColors.primary),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Ada pertanyaan tentang privasimu?',
                  style: TextStyle(fontSize: 13.5, color: AppColors.navy),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HelpCenterScreen()),
                ),
                child: const Text(
                  'Pusat Bantuan',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
