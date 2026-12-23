import 'package:flutter/material.dart';

import '../../../../core/backend/storage_urls.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/admin_format.dart';
import '../../data/admin_models.dart';
import '../../data/admin_store.dart';
import '../widgets/admin_widgets.dart';

/// Verifikasi Lapak: periksa pengajuan, lalu setujui atau tolak (dengan alasan).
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

  final _search = TextEditingController();
  final _note = TextEditingController();
  int _tab = 0;
  String? _selectedId;
  bool _noteError = false;
  bool _expanded = false;

  AdminStore get _store => AdminStore.instance;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    _store.addListener(_onStore);
  }

  @override
  void dispose() {
    _store.removeListener(_onStore);
    _search.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Dari Beranda: "Tinjau" pada antrean memilih pengajuan tertentu.
  void _onStore() {
    final id = _store.takeFocus();
    if (id == null || !mounted) return;
    for (var t = 0; t < _tabs.length; t++) {
      if (_store.submissionsBy(_tabs[t]).any((s) => s.id == id)) {
        setState(() {
          _tab = t;
          _selectedId = id;
          _search.clear();
          _note.clear();
          _noteError = false;
        });
        return;
      }
    }
  }

  void _select(String id) {
    setState(() {
      _selectedId = id;
      _note.clear();
      _noteError = false;
    });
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
    );
    if (!ok || !mounted) return;

    final error = await _store.decide(s.id, approve: false, note: _note.text);
    _afterDecision(error, 'Pengajuan ${s.name} ditolak');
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
        final status = _tabs[_tab];
        final query = _search.text.trim().toLowerCase();
        final list = [
          for (final s in _store.submissionsBy(status))
            if (query.isEmpty ||
                s.name.toLowerCase().contains(query) ||
                s.ownerName.toLowerCase().contains(query))
              s,
        ];
        final selected =
            list.where((s) => s.id == _selectedId).firstOrNull ??
                list.firstOrNull;

        final collapsed =
            !_expanded && query.isEmpty && list.length > kAdminCollapsedCount;
        final shown =
            collapsed ? list.take(kAdminCollapsedCount).toList() : list;

        const titles = ['Antrean terbaru', 'Lapak disetujui', 'Pengajuan ditolak'];

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            const AdminPageHeader(
              title: 'Verifikasi Lapak',
              subtitle:
                  'Periksa identitas, foto, dan lokasi sebelum menyetujui lapak.',
            ),
            const SizedBox(height: 16),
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
                _selectedId = null;
                _note.clear();
                _noteError = false;
              }),
            ),
            const SizedBox(height: 12),
            AppTextField(
              hint: 'Cari nama lapak atau pemilik...',
              controller: _search,
              fillColor: Colors.white,
              borderColor: AppColors.border,
            ),
            const SizedBox(height: 14),
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AdminSectionHeader(
                    title: titles[_tab],
                    subtitle:
                        '${shown.length} dari ${_store.count(status)} pengajuan',
                  ),
                  const SizedBox(height: 14),
                  if (list.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Tidak ada pengajuan yang cocok.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  else
                    for (final s in shown)
                      SelectableTile(
                        selected: s.id == selected?.id,
                        onTap: () => _select(s.id),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.name,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: s.id == selected?.id
                                    ? AppColors.primary
                                    : AppColors.navy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.queueLine,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${AdminFormat.short(s.sortKey)} · '
                              '${s.id == selected?.id ? 'Dipilih' : 'Lihat detail ›'}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  if (query.isEmpty && list.length > kAdminCollapsedCount)
                    ShowAllButton(
                      expanded: _expanded,
                      total: list.length,
                      onTap: () => setState(() => _expanded = !_expanded),
                    ),
                ],
              ),
            ),
            if (selected != null) ...[
              const SizedBox(height: 16),
              _DetailCard(
                submission: selected,
                note: _note,
                noteError: _noteError,
                onApprove: () => _approve(selected),
                onReject: () => _reject(selected),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.submission,
    required this.note,
    required this.noteError,
    required this.onApprove,
    required this.onReject,
  });

  final LapakSubmission submission;
  final TextEditingController note;
  final bool noteError;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final s = submission;
    final pending = s.status == SubmissionStatus.pending;

    final String statusText;
    final Color statusColor;
    final Color statusBg;
    switch (s.status) {
      case SubmissionStatus.pending:
        statusText = 'Menunggu';
        statusColor = AppColors.warning;
        statusBg = AppColors.warningLight;
      case SubmissionStatus.approved:
        statusText = 'Disetujui';
        statusColor = AppColors.success;
        statusBg = AppColors.successLight;
      case SubmissionStatus.rejected:
        statusText = 'Ditolak';
        statusColor = AppColors.error;
        statusBg = AppColors.errorLight;
    }

    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Detail pengajuan',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
              StatusPill(text: statusText, color: statusColor, background: statusBg),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            s.name,
            style: const TextStyle(
              fontSize: 26,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'ID ${s.code} · Diajukan ${AdminFormat.long(s.submittedAt)}',
            style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),
          LabeledValue(label: 'Pemilik', value: s.ownerName),
          LabeledValue(
            label: 'Kategori & mode',
            value: '${s.categoryLabel} · ${s.modeLabel}',
          ),
          LabeledValue(label: 'WhatsApp usaha', value: s.whatsapp),
          LabeledValue(label: 'Alamat', value: s.address),
          const Text(
            'Foto tempat usaha',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 10),
          if (s.photoPaths.isEmpty)
            const Text(
              'Belum ada foto.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          for (final path in s.photoPaths)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PhotoThumb(
                url: StorageUrls.lapakPhoto(path),
                width: double.infinity,
                height: 190,
                radius: 18,
              ),
            ),
          const SizedBox(height: 6),
          const AdminInfoBox(
            title: 'Sebelum memutuskan',
            body: 'Periksa foto usaha, kesesuaian kategori, alamat, dan kontak. '
                'Verifikasi berbeda dari status Buka/Tutup.',
          ),
          const SizedBox(height: 16),
          if (pending) ...[
            const Text(
              'Catatan peninjauan',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            AppTextField(
              hint: 'Tulis catatan atau alasan penolakan...',
              controller: note,
              keyboardType: TextInputType.multiline,
              minLines: 3,
              maxLines: 5,
            ),
            const NotePrivacyHint(),
            const SizedBox(height: 8),
            Text(
              'Alasan wajib diisi jika pengajuan ditolak.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: noteError ? FontWeight.w800 : FontWeight.w500,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DangerOutlineButton(
                    label: 'Tolak pengajuan',
                    onPressed: onReject,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PrimaryButton(
                    label: 'Setujui lapak',
                    height: 54,
                    onPressed: onApprove,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Keputusan dicatat dan terlihat oleh mitra di lapaknya.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
          ] else
            AdminInfoBox(
              title: s.status == SubmissionStatus.approved
                  ? 'Keputusan: disetujui'
                  : 'Keputusan: ditolak',
              tone: s.status == SubmissionStatus.approved
                  ? AdminTone.info
                  : AdminTone.danger,
              body: '${s.note ?? 'Tanpa catatan.'}'
                  '${s.decidedAt == null ? '' : '\n${AdminFormat.long(s.decidedAt!)}'}',
            ),
        ],
      ),
    );
  }
}
