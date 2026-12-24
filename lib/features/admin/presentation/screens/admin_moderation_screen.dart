import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../mitra/presentation/widgets/section_card.dart';
import '../../data/admin_format.dart';
import '../../data/admin_models.dart';
import '../../data/admin_store.dart';
import '../widgets/admin_widgets.dart';

/// Moderasi Konten: daftar laporan terbuka atas Kabar Lapak dan ulasan.
class AdminModerationScreen extends StatefulWidget {
  const AdminModerationScreen({super.key});

  @override
  State<AdminModerationScreen> createState() => _AdminModerationScreenState();
}

class _AdminModerationScreenState extends State<AdminModerationScreen> {
  int _tab = 0; // 0 semua, 1 kabar, 2 ulasan
  bool _expanded = false;

  AdminStore get _store => AdminStore.instance;

  ReportKind? get _kind => switch (_tab) {
    1 => ReportKind.news,
    2 => ReportKind.review,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final reports = _store.openReports(kind: _kind);
        final long = reports.length > kAdminCollapsedCount;
        final shown = long && !_expanded
            ? reports.take(kAdminCollapsedCount).toList()
            : reports;

        return AdminPage(
          title: 'Moderasi Konten',
          pullRefresh: true,
          subtitle: 'Tinjau laporan dari pelanggan',
          cardPadding: const EdgeInsets.all(12),
          card: SegmentTabs(
            labels: [
              'Semua (${_store.openCount()})',
              'Kabar (${_store.openCount(kind: ReportKind.news)})',
              'Ulasan (${_store.openCount(kind: ReportKind.review)})',
            ],
            selected: _tab,
            onChanged: (i) => setState(() {
              _tab = i;
              _expanded = false;
            }),
          ),
          children: [
            if (reports.isEmpty)
              const EmptyState(
                icon: Icons.shield_outlined,
                title: 'Semua laporan sudah ditinjau.',
              )
            else
              AdminListTitle(
                title: 'Laporan perlu ditinjau',
                subtitle: shown.length < reports.length
                    ? '${shown.length} dari ${reports.length} laporan terbuka'
                    : '${reports.length} laporan terbuka',
              ),
            for (final r in shown)
              AdminListCard(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReportDetailScreen(report: r),
                  ),
                ),
                child: Column(
                  children: [
                    AdminTitleRow(
                      title: '${r.kindLabel} · ${r.targetName}',
                      subtitle: r.code,
                      chip: ToneChip(r.reasonTitle, AdminTone.danger),
                    ),
                    const SizedBox(height: 12),
                    AdminQuoteBox(
                      child: Text(
                        '“${r.reasonQuote}”',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: AppText.body,
                          height: 1.4,
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                    AdminCardFooter(
                      note: AdminFormat.short(r.reportedAt),
                      action: 'Tinjau laporan ›',
                    ),
                  ],
                ),
              ),
            if (long)
              ShowAllButton(
                expanded: _expanded,
                total: reports.length,
                onTap: () => setState(() => _expanded = !_expanded),
              ),
          ],
        );
      },
    );
  }
}

/// Detail laporan: pertahankan atau sembunyikan konten (dengan alasan).
/// Kritik yang wajar tidak dihapus.
class ReportDetailScreen extends StatefulWidget {
  const ReportDetailScreen({super.key, required this.report});

  final ContentReport report;

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  final _note = TextEditingController();
  bool _noteError = false;

  AdminStore get _store => AdminStore.instance;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _keep() async {
    final r = widget.report;
    final ok = await showConfirmDialog(
      context,
      icon: Icons.check_circle_outline,
      title: 'Pertahankan Konten?',
      message: 'Konten tetap tampil dan laporan ${r.code} ditandai selesai.',
      confirmLabel: 'Ya, Pertahankan',
    );
    if (!ok || !mounted) return;

    final error = await _store.resolveReport(
      r.id,
      hide: false,
      note: _note.text,
    );
    _afterDecision(error, 'Konten dipertahankan');
  }

  Future<void> _hide() async {
    if (_note.text.trim().isEmpty) {
      setState(() => _noteError = true);
      _snack('Tulis alasan menyembunyikan konten terlebih dahulu');
      return;
    }
    final ok = await showConfirmDialog(
      context,
      icon: Icons.visibility_off_outlined,
      title: 'Sembunyikan Konten?',
      message:
          'Konten tidak akan tampil lagi bagi pengguna. Alasanmu dicatat '
          'di riwayat moderasi.',
      confirmLabel: 'Ya, Sembunyikan',
      danger: true,
    );
    if (!ok || !mounted) return;

    final error = await _store.resolveReport(
      widget.report.id,
      hide: true,
      note: _note.text,
    );
    _afterDecision(error, 'Konten disembunyikan');
  }

  void _afterDecision(String? error, String message) {
    if (!mounted) return;
    _snack(error ?? message);
    if (error == null) Navigator.pop(context); // gagal: catatan tetap ada
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final isNews = r.kind == ReportKind.news;

    return AdminPage(
      title: 'Detail laporan',
      subtitle: '${r.code} · ${isNews ? 'Kabar Lapak' : 'Ulasan'}',
      showBack: true,
      card: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminTitleRow(
            title: r.targetName,
            subtitle:
                'Dilaporkan pelanggan · ${AdminFormat.long(r.reportedAt)}',
            chip: const ToneChip('Terbuka', AdminTone.warning),
            large: true,
          ),
          const SizedBox(height: 16),
          AdminInfoBox(
            title: r.reasonTitle,
            body: '“${r.reasonQuote}”',
            tone: AdminTone.danger,
          ),
          const SizedBox(height: 12),
          AdminQuoteBox(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminNote(
                  '${isNews ? 'KABAR' : 'ULASAN'} ASLI'
                  '${r.contentHidden ? ' · SUDAH DISEMBUNYIKAN' : ''}',
                ),
                const SizedBox(height: 6),
                Text(
                  r.contentTitle,
                  style: const TextStyle(
                    fontSize: AppText.section,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  r.contentBody.isEmpty ? 'Tanpa teks.' : '“${r.contentBody}”',
                  style: const TextStyle(
                    fontSize: AppText.body,
                    height: 1.45,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 8),
                AdminNote('Diterbitkan ${AdminFormat.long(r.publishedAt)}'),
              ],
            ),
          ),
        ],
      ),
      children: [
        const AdminInfoBox(
          title: 'Tinjau konteks sebelum bertindak',
          body:
              'Laporan belum membuktikan pelanggaran. Kritik yang wajar tidak '
              'dihapus; sembunyikan hanya konten yang melanggar pedoman.',
        ),
        SectionCard(
          title: 'Catatan keputusan',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                hint: 'Tulis hasil pemeriksaan dan alasan tindakan...',
                controller: _note,
                keyboardType: TextInputType.multiline,
                minLines: 3,
                maxLines: 5,
              ),
              const NotePrivacyHint(),
              AdminFieldError(
                'Alasan wajib jika konten disembunyikan.',
                strong: _noteError,
              ),
              const SizedBox(height: 16),
              PrimaryButton(label: 'Pertahankan konten', onPressed: _keep),
              const SizedBox(height: 10),
              DangerOutlineButton(
                label: 'Sembunyikan konten',
                onPressed: _hide,
              ),
              const SizedBox(height: 12),
              const AdminNote(
                'Belum ada keputusan. Semua tindakan dicatat di riwayat '
                'moderasi.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
