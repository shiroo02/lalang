import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../../core/session/profile_store.dart';
import '../../../admin/data/admin_models.dart' show InfoItem;
import '../../data/support_content.dart';
import '../widgets/info_loader.dart';
import '../widgets/sections_view.dart';

/// Panduan untuk Pelanggan atau Mitra (sesuai peran), ditambah artikel dan
/// pengumuman dari admin.
class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  bool get _mitra => ProfileStore.instance.role == 'mitra';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false, // hero mengisi area status bar
        child: SingleChildScrollView(
          child: Column(
            children: [
              LalangHero(
                height: 0,
                showBack: true,
                title: Text(
                  _mitra ? 'Panduan Menjadi Mitra' : 'Panduan Memakai Lalang',
                ),
                subtitle: _mitra
                    ? 'Lalang · Tips mengelola lapak'
                    : 'Lalang · Cara menemukan usaha terdekat',
              ),
              ElevatedFormCard(
                padding: const EdgeInsets.all(16),
                child: InfoLoader(builder: _content),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, List<InfoItem> items) {
    final guide = SupportContent.guideFrom(items, mitra: _mitra);
    final news = [
      for (final i in items.reversed)
        if (i.type == 'Pengumuman' || i.type == 'Artikel') i,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < guide.length; i++)
          _InfoCard(
            section: guide[i],
            badge: Text(
              '${i + 1}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        if (news.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 6, bottom: 12),
            child: Text(
              'Artikel & pengumuman',
              style: TextStyle(
                fontSize: AppText.button,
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
              color: Colors.white,
            ),
          ),
        const HelpCenterLink('Masih bingung? Tanya admin.'),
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
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primary,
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
                    fontSize: AppText.button,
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
                        fontSize: AppText.body,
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
