import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/session/profile_store.dart';
import '../../../admin/data/admin_models.dart' show InfoItem;
import '../../data/support_content.dart';
import '../widgets/info_loader.dart';
import 'help_center_screen.dart';

/// Panduan untuk Pelanggan atau Mitra (sesuai peran), ditambah artikel dan
/// pengumuman dari admin.
class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  bool get _mitra => ProfileStore.instance.role == 'mitra';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          ScreenHeader(
            showBack: true,
            title: _mitra ? 'Panduan Menjadi Mitra' : 'Panduan Memakai Lalang',
            subtitle: _mitra
                ? 'Lalang · Tips mengelola lapak'
                : 'Lalang · Cara menemukan usaha terdekat',
          ),
          Expanded(
            child: SafeArea(top: false, child: InfoLoader(builder: _content)),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, List<InfoItem> items) {
    final guide = SupportContent.guideFrom(items, mitra: _mitra);
    final news = [
      for (final i in items.reversed)
        if (i.type == 'Pengumuman' || i.type == 'Artikel') i,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        for (var i = 0; i < guide.length; i++)
          _InfoCard(
            section: guide[i],
            badge: Text(
              '${i + 1}',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
        if (news.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 6, bottom: 12),
            child: Text(
              'Artikel & pengumuman',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
          ),
        for (final n in news)
          _InfoCard(
            section: ContentSection(n.title, [n.body]),
            badge: Icon(
              n.type == 'Pengumuman'
                  ? Icons.campaign_outlined
                  : Icons.article_outlined,
              size: 18,
              color: AppColors.primary,
            ),
          ),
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
                  'Masih bingung? Tanya admin.',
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.section, required this.badge});

  final ContentSection section;
  final Widget badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: badge,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  section.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                for (final p in section.paragraphs)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      p,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.55,
                        color: AppColors.textSecondary,
                      ),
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
