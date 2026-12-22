import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../admin/data/admin_models.dart' show ReportKind;
import '../../../admin/data/admin_store.dart';

class _ReportDraft {
  const _ReportDraft(this.reason, this.note);

  final String reason;
  final String note;
}

/// Lembar "Laporkan kabar / ulasan": pelanggan memilih alasan (+ keterangan
/// opsional), lalu laporan masuk ke antrean Moderasi admin.
/// TODO: implement backend — kirim laporan ke server (satu laporan per akun).
class ReportSheet {
  ReportSheet._();

  static const List<String> _newsReasons = [
    'Informasi menyesatkan',
    'Spam atau iklan berlebihan',
    'Konten tidak pantas',
    'Kontak tidak relevan',
    'Lainnya',
  ];

  static const List<String> _reviewReasons = [
    'Spam atau iklan',
    'Bahasa kasar atau menyerang',
    'Tidak relevan dengan lapak',
    'Memuat data pribadi',
    'Lainnya',
  ];

  /// [dedupeKey] mencegah konten yang sama dilaporkan berulang kali.
  static Future<void> show(
    BuildContext context, {
    required ReportKind kind,
    required String targetName,
    required String contentTitle,
    required String contentBody,
    required String dedupeKey,
    DateTime? publishedAt,
    String? newsId,
  }) async {
    final messenger = ScaffoldMessenger.of(context);

    final draft = await showModalBottomSheet<_ReportDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      barrierColor: AppColors.navy.withValues(alpha: 0.45),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => _ReportForm(
        isNews: kind == ReportKind.news,
        targetName: targetName,
        reasons: kind == ReportKind.news ? _newsReasons : _reviewReasons,
      ),
    );
    if (draft == null) return;

    // TODO: implement backend
    final accepted = AdminStore.instance.submitReport(
      kind: kind,
      targetName: targetName,
      reasonTitle: draft.reason,
      reasonNote: draft.note,
      contentTitle: contentTitle,
      contentBody: contentBody,
      publishedAt: publishedAt ?? DateTime.now(),
      newsId: newsId,
      dedupeKey: dedupeKey,
    );

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          accepted
              ? 'Terima kasih, laporanmu sudah kami terima.'
              : 'Kamu sudah melaporkan ini sebelumnya.',
        ),
      ),
    );
  }
}

class _ReportForm extends StatefulWidget {
  const _ReportForm({
    required this.isNews,
    required this.targetName,
    required this.reasons,
  });

  final bool isNews;
  final String targetName;
  final List<String> reasons;

  @override
  State<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<_ReportForm> {
  final _note = TextEditingController();
  int? _selected;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    final i = _selected;
    if (i == null) return;
    var note = _note.text.trim();
    if (note.length > 200) note = note.substring(0, 200);
    Navigator.pop(context, _ReportDraft(widget.reasons[i], note));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                widget.isNews ? 'Laporkan kabar' : 'Laporkan ulasan',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.targetName,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Laporanmu akan ditinjau admin. Kritik yang wajar tidak akan '
                'dihapus; hanya konten yang melanggar pedoman yang disembunyikan.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Alasan laporan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
              for (var i = 0; i < widget.reasons.length; i++)
                InkWell(
                  onTap: () => setState(() => _selected = i),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Icon(
                          _selected == i
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: _selected == i
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.reasons[i],
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              AppTextField(
                hint: 'Tambahkan keterangan (opsional, maks. 200 huruf)',
                controller: _note,
                keyboardType: TextInputType.multiline,
                minLines: 2,
                maxLines: 4,
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Kirim Laporan',
                leadingIcon: Icons.flag_outlined,
                onPressed: _selected == null ? null : _submit,
              ),
              const SizedBox(height: 4),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Batal',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
