import 'package:flutter/material.dart';

import '../../../../core/backend/auth_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/option_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../admin/data/admin_models.dart' show ReportKind;
import '../../data/report_repository.dart';

class _ReportDraft {
  const _ReportDraft(this.reason, this.note);

  final String reason;
  final String note;
}

/// Lembar "Laporkan kabar / ulasan": pelanggan memilih alasan (+ keterangan
/// opsional), lalu laporan masuk ke antrean Moderasi admin.
/// Server hanya menerima satu laporan per akun untuk konten yang sama.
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

  /// [targetId]: id kabar atau ulasan, sesuai [kind].
  static Future<void> show(
    BuildContext context, {
    required ReportKind kind,
    required String targetName,
    required String targetId,
  }) async {
    final messenger = ScaffoldMessenger.of(context);

    final draft = await AppSheet.show<_ReportDraft>(
      context,
      _ReportForm(
        isNews: kind == ReportKind.news,
        targetName: targetName,
        reasons: kind == ReportKind.news ? _newsReasons : _reviewReasons,
      ),
    );
    if (draft == null) return;

    var message = 'Terima kasih, laporanmu sudah kami terima.';
    try {
      await ReportRepository.submit(
        kind: kind,
        targetId: targetId,
        reason: draft.reason,
        note: draft.note,
      );
    } catch (e) {
      message = AuthService.messageFor(e);
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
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
    return AppSheet(
      title: widget.isNews ? 'Laporkan kabar' : 'Laporkan ulasan',
      subtitle: widget.targetName,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Laporanmu akan ditinjau admin. Kritik yang wajar tidak akan '
            'dihapus; hanya konten yang melanggar pedoman yang disembunyikan.',
            style: TextStyle(
              fontSize: AppText.body,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Alasan laporan',
            style: TextStyle(
              fontSize: AppText.body,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 10),
          for (final (i, reason) in widget.reasons.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OptionCard(
                title: reason,
                selected: _selected == i,
                onTap: () => setState(() => _selected = i),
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
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Kirim Laporan',
            trailingIcon: Icons.flag_outlined,
            danger: true,
            onPressed: _selected == null ? null : _submit,
          ),
        ],
      ),
    );
  }
}
