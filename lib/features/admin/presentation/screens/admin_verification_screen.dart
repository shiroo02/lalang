import 'package:flutter/material.dart';

import '../../../../core/backend/storage_urls.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../mitra/presentation/widgets/location_preview_map.dart';
import '../../../mitra/presentation/widgets/section_card.dart';
import '../../data/admin_format.dart';
import '../../data/admin_models.dart';
import '../../data/admin_store.dart';
import '../widgets/admin_widgets.dart';

/// Verifikasi Lapak: daftar pengajuan per status, bisa dicari.
class AdminVerificationScreen extends StatefulWidget {
  const AdminVerificationScreen({super.key});

  @override
  State<AdminVerificationScreen> createState() =>
      _AdminVerificationScreenState();
}

class _AdminVerificationScreenState extends State<AdminVerificationScreen> {
  static const List<SubmissionStatus> _tabs = [
    SubmissionStatus.pending,
    SubmissionStatus.approved,
    SubmissionStatus.rejected,
  ];
  static const _titles = [
    'Antrean terbaru',
    'Lapak disetujui',
    'Pengajuan ditolak',
  ];

  final _search = TextEditingController();
  int _tab = 0;
  bool _expanded = false;

  AdminStore get _store => AdminStore.instance;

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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final status = _tabs[_tab];
        final query = _search.text.trim().toLowerCase();
        final list = [
          for (final s in _store.submissionsBy(status))
            if (query.isEmpty ||
                s.name.toLowerCase().contains(query) ||
                s.ownerName.toLowerCase().contains(query))
              s,
        ];
        final long = query.isEmpty && list.length > kAdminCollapsedCount;
        final shown = long && !_expanded
            ? list.take(kAdminCollapsedCount).toList()
            : list;

        return AdminPage(
          title: 'Verifikasi Lapak',
          subtitle:
              'Periksa identitas, foto, dan lokasi sebelum menyetujui lapak.',
          cardPadding: const EdgeInsets.all(16),
          card: Column(
            children: [
              AppTextField(
                hint: 'Cari nama lapak atau pemilik...',
                prefixIcon: Icons.search,
                controller: _search,
              ),
              const SizedBox(height: 12),
              SegmentTabs(
                labels: [
                  'Menunggu (${_store.pendingCount})',
                  'Disetujui (${_store.approvedCount})',
                  'Ditolak (${_store.rejectedCount})',
                ],
                selected: _tab,
                onChanged: (i) => setState(() {
                  _tab = i;
                  _expanded = false;
                }),
              ),
            ],
          ),
          children: [
            AdminListTitle(
              title: _titles[_tab],
              subtitle:
                  '${shown.length} dari ${_store.count(status)} pengajuan',
            ),
            if (list.isEmpty)
              const EmptyState(
                icon: Icons.verified_outlined,
                title: 'Tidak ada pengajuan yang cocok.',
              ),
            for (final s in shown)
              AdminListCard(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SubmissionDetailScreen(submission: s),
                  ),
                ),
                child: Column(
                  children: [
                    AdminTitleRow(
                      title: s.name,
                      subtitle: s.queueLine,
                      chip: ToneChip.submission(s.status),
                    ),
                    AdminCardFooter(
                      note: AdminFormat.short(s.sortKey),
                      action: 'Lihat detail ›',
                    ),
                  ],
                ),
              ),
            if (long)
              ShowAllButton(
                expanded: _expanded,
                total: list.length,
                onTap: () => setState(() => _expanded = !_expanded),
              ),
          ],
        );
      },
    );
  }
}

/// Detail pengajuan: setujui, atau tolak dengan alasan.
class SubmissionDetailScreen extends StatefulWidget {
  const SubmissionDetailScreen({super.key, required this.submission});

  final LapakSubmission submission;

  @override
  State<SubmissionDetailScreen> createState() => _SubmissionDetailScreenState();
}

class _SubmissionDetailScreenState extends State<SubmissionDetailScreen> {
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

  Future<void> _approve(LapakSubmission s) async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.verified_user_outlined,
      title: 'Setujui Lapak Ini?',
      message:
          '${s.name} akan disetujui dan mitra bisa membukanya untuk pelanggan.',
      confirmLabel: 'Ya, Setujui',
    );
    if (!ok || !mounted) return;

    final error = await _store.decide(s.id, approve: true, note: _note.text);
    _afterDecision(error, '${s.name} disetujui');
  }

  Future<void> _reject(LapakSubmission s) async {
    if (_note.text.trim().isEmpty) {
      setState(() => _noteError = true);
      _snack('Tulis alasan penolakan terlebih dahulu');
      return;
    }
    final ok = await showConfirmDialog(
      context,
      icon: Icons.block,
      title: 'Tolak Pengajuan Ini?',
      message: 'Alasan penolakan akan terlihat oleh mitra di lapaknya.',
      confirmLabel: 'Ya, Tolak',
      danger: true,
    );
    if (!ok || !mounted) return;

    final error = await _store.decide(s.id, approve: false, note: _note.text);
    _afterDecision(error, 'Pengajuan ${s.name} ditolak');
  }

  void _afterDecision(String? error, String message) {
    if (!mounted) return;
    _snack(error ?? message);
    if (error == null) Navigator.pop(context); // gagal: catatan tetap ada
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final s =
            _store.allSubmissions
                .where((s) => s.id == widget.submission.id)
                .firstOrNull ??
            widget.submission;

        return AdminPage(
          title: 'Detail pengajuan',
          subtitle:
              'ID ${s.code} · Diajukan ${AdminFormat.long(s.submittedAt)}',
          showBack: true,
          card: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdminTitleRow(
                title: s.name,
                chip: ToneChip.submission(s.status),
                large: true,
              ),
              const Divider(height: 33, color: AppColors.border),
              LabeledValue(label: 'Pemilik', value: s.ownerName),
              LabeledValue(
                label: 'Kategori & mode',
                value: '${s.categoryLabel} · ${s.modeLabel}',
              ),
              LabeledValue(label: 'WhatsApp usaha', value: s.whatsapp),
              LabeledValue(label: 'Alamat', value: s.address),
              if (s.point != null) ...[
                LocationPreviewMap(point: s.point!, height: 160),
                const SizedBox(height: 16),
              ],
              const Text(
                'Foto tempat usaha',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 10),
              if (s.photoPaths.isEmpty) const AdminNote('Belum ada foto.'),
              for (final (i, path) in s.photoPaths.indexed) ...[
                if (i > 0) const SizedBox(height: 10),
                PhotoThumb(
                  url: StorageUrls.lapakPhoto(path),
                  width: double.infinity,
                  height: 190,
                  radius: 20,
                ),
              ],
            ],
          ),
          children: [
            const AdminInfoBox(
              title: 'Sebelum memutuskan',
              body:
                  'Periksa foto usaha, kesesuaian kategori, alamat, dan '
                  'kontak. Verifikasi berbeda dari status Buka/Tutup.',
            ),
            if (s.status == SubmissionStatus.pending)
              SectionCard(
                title: 'Catatan peninjauan',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppTextField(
                      hint: 'Tulis catatan atau alasan penolakan...',
                      controller: _note,
                      keyboardType: TextInputType.multiline,
                      minLines: 3,
                      maxLines: 5,
                    ),
                    const NotePrivacyHint(),
                    AdminFieldError(
                      'Alasan wajib diisi jika pengajuan ditolak.',
                      strong: _noteError,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: DangerOutlineButton(
                            label: 'Tolak pengajuan',
                            onPressed: () => _reject(s),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: PrimaryButton(
                            label: 'Setujui lapak',
                            onPressed: () => _approve(s),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const AdminNote(
                      'Keputusan dicatat dan terlihat oleh mitra di lapaknya.',
                    ),
                  ],
                ),
              )
            else
              AdminInfoBox(
                title: s.status == SubmissionStatus.approved
                    ? 'Keputusan: disetujui'
                    : 'Keputusan: ditolak',
                tone: s.status == SubmissionStatus.approved
                    ? AdminTone.success
                    : AdminTone.danger,
                body:
                    '${s.note ?? 'Tanpa catatan.'}'
                    '${s.decidedAt == null ? '' : '\n${AdminFormat.long(s.decidedAt!)}'}',
              ),
          ],
        );
      },
    );
  }
}
