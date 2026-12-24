import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/elevated_form_card.dart';
import '../../../../core/widgets/lalang_hero.dart';
import '../../../admin/data/admin_models.dart' show InfoItem;
import '../../data/support_content.dart';
import '../widgets/info_loader.dart';

/// Pusat Bantuan di dalam aplikasi: FAQ (bisa dicari) + kontak admin.
/// TODO: buka WhatsApp/email langsung (url_launcher) — sementara salin kontak.
class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<FaqGroup> _groups(List<FaqGroup> all) {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return all;
    return [
      for (final g in all)
        if (g.items.any(
          (i) =>
              i.question.toLowerCase().contains(q) ||
              i.answer.toLowerCase().contains(q),
        ))
          FaqGroup(g.title, [
            for (final i in g.items)
              if (i.question.toLowerCase().contains(q) ||
                  i.answer.toLowerCase().contains(q))
                i,
          ]),
    ];
  }

  Future<void> _copy(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$label disalin')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false, // hero mengisi area status bar
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            children: [
              const LalangHero(
                showBack: true,
                title: Text('Pusat Bantuan'),
                subtitle: 'Jawaban cepat untukmu',
              ),
              InfoLoader(builder: _content),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, List<InfoItem> items) {
    final groups = _groups(SupportContent.faqFrom(items));

    return Column(
      children: [
        ElevatedFormCard(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            style: const TextStyle(fontSize: AppText.body, color: AppColors.navy),
            decoration: InputDecoration(
              hintText: 'Cari pertanyaan...',
              hintStyle: const TextStyle(
                fontSize: AppText.body,
                color: AppColors.textSecondary,
              ),
              prefixIcon: const Icon(Icons.search, color: AppColors.primary),
              filled: true,
              fillColor: AppColors.fieldFill,
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (groups.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'Tidak ada pertanyaan yang cocok.\n'
                      'Coba kata lain atau hubungi admin di bawah.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              for (final g in groups) ...[
                if (g.title.isNotEmpty) ...[
                  Text(
                    g.title,
                    style: const TextStyle(
                      fontSize: AppText.button,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                for (final item in g.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: Colors.white,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: ExpansionTile(
                        key: PageStorageKey('${g.title}-${item.question}'),
                        shape: const Border(),
                        collapsedShape: const Border(),
                        iconColor: AppColors.primary,
                        collapsedIconColor: AppColors.textSecondary,
                        tilePadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 2,
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          18,
                          0,
                          18,
                          16,
                        ),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        title: Text(
                          item.question,
                          style: const TextStyle(
                            fontSize: AppText.body,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        children: [
                          Text(
                            item.answer,
                            style: const TextStyle(
                              fontSize: AppText.body,
                              height: 1.55,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
              ],
              _ContactCard(
                onCopyWhatsApp: () =>
                    _copy('Nomor WhatsApp', '+${SupportContent.adminWhatsApp}'),
                onCopyEmail: () => _copy('Email', SupportContent.adminEmail),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({required this.onCopyWhatsApp, required this.onCopyEmail});

  final VoidCallback onCopyWhatsApp;
  final VoidCallback onCopyEmail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Masih butuh bantuan?',
            style: TextStyle(
              fontSize: AppText.section,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Hubungi admin Lalang. Kami siap membantu.',
            style: TextStyle(fontSize: AppText.body, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          _ContactRow(
            icon: Icons.chat,
            label: 'WhatsApp',
            value: '+${SupportContent.adminWhatsApp}',
            onCopy: onCopyWhatsApp,
          ),
          const SizedBox(height: 10),
          _ContactRow(
            icon: Icons.mail_outline,
            label: 'Email',
            value: SupportContent.adminEmail,
            onCopy: onCopyEmail,
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onCopy,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: AppText.caption,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onCopy,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(48, 48),
            ),
            child: const Text(
              'Salin',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
