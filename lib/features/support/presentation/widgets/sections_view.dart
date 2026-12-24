import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../data/support_content.dart';
import '../screens/help_center_screen.dart';

/// Bagian bernomor untuk Kebijakan Privasi dan Ketentuan Layanan.
class SectionsView extends StatelessWidget {
  const SectionsView({
    super.key,
    required this.updated,
    required this.sections,
  });

  final String updated;
  final List<ContentSection> sections;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Terakhir diperbarui: $updated',
          style: const TextStyle(
            fontSize: AppText.caption,
            color: AppColors.textSecondary,
          ),
        ),
        for (final (i, section) in sections.indexed) ...[
          const SizedBox(height: 22),
          Text(
            '${sections.length > 1 ? '${i + 1}. ' : ''}${section.title}',
            style: const TextStyle(
              fontSize: AppText.button,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          for (final p in section.paragraphs)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                p,
                style: const TextStyle(
                  fontSize: AppText.body,
                  height: 1.6,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
        ],
        const SizedBox(height: 24),
        const HelpCenterLink('Ada pertanyaan?'),
      ],
    );
  }
}

/// Ajakan ke Pusat Bantuan di akhir layar panduan dan kebijakan.
class HelpCenterLink extends StatelessWidget {
  const HelpCenterLink(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.headset_mic_outlined, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: AppText.body,
                    height: 1.5,
                    color: AppColors.navy,
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HelpCenterScreen()),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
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
      ),
    );
  }
}
