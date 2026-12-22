import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../data/support_content.dart';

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

  List<FaqGroup> get _groups {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return SupportContent.faq;
    return [
      for (final g in SupportContent.faq)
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label disalin')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groups;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          const ScreenHeader(
            showBack: true,
            title: 'Pusat Bantuan',
            subtitle: 'Lalang · Jawaban cepat untuk pertanyaanmu',
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                children: [
                  TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(fontSize: 15, color: AppColors.navy),
                    decoration: InputDecoration(
                      hintText: 'Cari pertanyaan...',
                      hintStyle: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                      prefixIcon:
                          const Icon(Icons.search, color: AppColors.primary),
                      filled: true,
                      fillColor: Colors.white,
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
                  const SizedBox(height: 20),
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
                    Text(
                      g.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          dividerColor: Colors.transparent,
                        ),
                        child: Column(
                          children: [
                            for (var i = 0; i < g.items.length; i++) ...[
                              ExpansionTile(
                                key: PageStorageKey('${g.title}-${g.items[i].question}'),
                                shape: const Border(),
                                collapsedShape: const Border(),
                                iconColor: AppColors.primary,
                                collapsedIconColor: AppColors.textSecondary,
                                tilePadding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 2,
                                ),
                                childrenPadding:
                                    const EdgeInsets.fromLTRB(18, 0, 18, 16),
                                expandedCrossAxisAlignment:
                                    CrossAxisAlignment.start,
                                title: Text(
                                  g.items[i].question,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                                children: [
                                  Text(
                                    g.items[i].answer,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.55,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              if (i < g.items.length - 1)
                                const Divider(height: 1, color: AppColors.border),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],
                  _ContactCard(
                    onCopyWhatsApp: () => _copy(
                      'Nomor WhatsApp',
                      '+${SupportContent.adminWhatsApp}',
                    ),
                    onCopyEmail: () => _copy('Email', SupportContent.adminEmail),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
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
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Masih butuh bantuan?',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Hubungi admin Lalang. Kami siap membantu.',
            style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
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
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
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
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onCopy,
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
