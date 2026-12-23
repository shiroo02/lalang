import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/admin_format.dart';
import '../../data/admin_models.dart';
import '../../data/admin_store.dart';
import '../widgets/admin_widgets.dart';

/// Moderasi Konten: tinjau laporan Kabar Lapak / ulasan, lalu pertahankan atau
/// sembunyikan (dengan alasan). Kritik yang wajar tidak dihapus.
class AdminModerationScreen extends StatefulWidget {
  const AdminModerationScreen({super.key});

  @override
  State<AdminModerationScreen> createState() => _AdminModerationScreenState();
}

class _AdminModerationScreenState extends State<AdminModerationScreen> {
  static const int _collapsedCount = 3;

  final _note = TextEditingController();
  int _tab = 0; // 0 semua, 1 kabar, 2 ulasan
  bool _expanded = false;
  String? _selectedId;
  bool _noteError = false;

  AdminStore get _store => AdminStore.instance;

  ReportKind? get _kind => switch (_tab) {
        1 => ReportKind.news,
        2 => ReportKind.review,
        _ => null,
      };

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _select(String id) {
    setState(() {
      _selectedId = id;
      _note.clear();
      _noteError = false;
    });
  }

  Future<void> _keep(ContentReport r) async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.check_circle_outline,
      title: 'Pertahankan Konten?',
      message: 'Konten tetap tampil dan laporan ${r.code} ditandai selesai.',
      confirmLabel: 'Ya, Pertahankan',
    );
    if (!ok || !mounted) return;

    final error =
        await _store.resolveReport(r.id, hide: false, note: _note.text);
    _afterDecision(error, 'Konten dipertahankan');
  }

  Future<void> _hide(ContentReport r) async {
    if (_note.text.trim().isEmpty) {
      setState(() => _noteError = true);
      _snack('Tulis alasan menyembunyikan konten terlebih dahulu');
      return;
    }
    final ok = await showConfirmDialog(
      context,
      icon: Icons.visibility_off_outlined,
      title: 'Sembunyikan Konten?',
      message: 'Konten tidak akan tampil lagi bagi pengguna. Alasanmu dicatat '
          'di riwayat moderasi.',
      confirmLabel: 'Ya, Sembunyikan',
    );
    if (!ok || !mounted) return;

    final error =
        await _store.resolveReport(r.id, hide: true, note: _note.text);
    _afterDecision(error, 'Konten disembunyikan');
  }

  void _afterDecision(String? error, String message) {
    if (!mounted) return;
    if (error != null) return _snack(error); // catatan tetap ada
    _note.clear();
    setState(() {
      _noteError = false;
      _selectedId = null;
    });
    _snack(message);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final reports = _store.openReports(kind: _kind);
        final shown = _expanded
            ? reports
            : reports.take(_collapsedCount).toList();
        final selected =
            reports.where((r) => r.id == _selectedId).firstOrNull ??
                reports.firstOrNull;

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const AdminPageHeader(
              title: 'Moderasi Konten',
              subtitle: 'Tinjau laporan ulasan dan Kabar Lapak dari pelanggan.',
            ),
            const SizedBox(height: 16),
            SegmentTabs(
              labels: [
                'Semua (${_store.openCount()})',
                'Kabar (${_store.openCount(kind: ReportKind.news)})',
                'Ulasan (${_store.openCount(kind: ReportKind.review)})',
              ],
              selected: _tab,
              onChanged: (i) => setState(() {
                _tab = i;
                _selectedId = null;
                _expanded = false;
                _note.clear();
                _noteError = false;
              }),
            ),
            const SizedBox(height: 14),
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdminSectionHeader(
                    title: 'Laporan perlu ditinjau',
                    subtitle: reports.length > _collapsedCount && !_expanded
                        ? '$_collapsedCount dari ${reports.length} laporan terbuka'
                        : '${reports.length} laporan terbuka',
                  ),
                  const SizedBox(height: 14),
                  if (reports.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Semua laporan sudah ditinjau.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    for (final r in shown)
                      SelectableTile(
                        selected: r.id == selected?.id,
                        onTap: () => _select(r.id),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${r.kindLabel} · ${r.targetName}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: r.id == selected?.id
                                    ? AppColors.primary
                                    : AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              r.reasonTitle,
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${r.code} · ${AdminFormat.short(r.reportedAt)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  if (reports.length > _collapsedCount)
                    ShowAllButton(
                      expanded: _expanded,
                      total: reports.length,
                      onTap: () => setState(() => _expanded = !_expanded),
                    ),
                ],
              ),
            ),
            if (selected != null) ...[
              const SizedBox(height: 16),
              _ReportDetail(
                report: selected,
                note: _note,
                noteError: _noteError,
                onKeep: () => _keep(selected),
                onHide: () => _hide(selected),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ReportDetail extends StatelessWidget {
  const _ReportDetail({
    required this.report,
    required this.note,
    required this.noteError,
    required this.onKeep,
    required this.onHide,
  });

  final ContentReport report;
  final TextEditingController note;
  final bool noteError;
  final VoidCallback onKeep;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final isNews = r.kind == ReportKind.news;

    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${r.code} · ${isNews ? 'Kabar Lapak' : 'Ulasan'}',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const StatusPill(
                text: 'Terbuka',
                color: AppColors.warning,
                background: AppColors.warningLight,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            r.targetName,
            style: const TextStyle(
              fontSize: 26,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Dilaporkan pelanggan · ${AdminFormat.long(r.reportedAt)}',
            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          AdminInfoBox(
            title: r.reasonTitle,
            body: '“${r.reasonQuote}”',
            tone: AdminTone.warning,
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.fieldFill,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${isNews ? 'KABAR' : 'ULASAN'} ASLI${r.contentHidden ? ' · SUDAH DISEMBUNYIKAN' : ''}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  r.contentTitle,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  r.contentBody.isEmpty
                      ? 'Tanpa teks.'
                      : '“${r.contentBody}”',
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Diterbitkan ${AdminFormat.long(r.publishedAt)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const AdminInfoBox(
            title: 'Tinjau konteks sebelum bertindak',
            body: 'Laporan belum membuktikan pelanggaran. Kritik yang wajar tidak '
                'dihapus; sembunyikan hanya konten yang melanggar pedoman.',
          ),
          const SizedBox(height: 16),
          const Text(
            'Catatan keputusan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 8),
          AppTextField(
            hint: 'Tulis hasil pemeriksaan dan alasan tindakan...',
            controller: note,
            keyboardType: TextInputType.multiline,
            minLines: 3,
            maxLines: 5,
          ),
          const NotePrivacyHint(),
          const SizedBox(height: 8),
          Text(
            'Alasan wajib jika konten disembunyikan.',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: noteError ? FontWeight.w800 : FontWeight.w500,
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: 14),
          PrimaryButton(label: 'Pertahankan konten', onPressed: onKeep),
          const SizedBox(height: 10),
          DangerOutlineButton(label: 'Sembunyikan konten', onPressed: onHide),
          const SizedBox(height: 12),
          const Text(
            'Belum ada keputusan. Semua tindakan dicatat di riwayat moderasi.',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
