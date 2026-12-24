import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../mitra/presentation/widgets/section_card.dart';
import '../../data/admin_format.dart';
import '../../data/admin_models.dart';
import '../../data/admin_store.dart';
import '../../export/admin_export_builder.dart';
import '../../export/export_models.dart';
import '../../export/pdf_exporter.dart';
import '../../export/xlsx_exporter.dart';
import '../widgets/admin_widgets.dart';

/// Ekspor Data: admin memilih data penting, membuat rekap PDF atau Excel,
/// lalu menyimpannya (Android: dialog simpan sistem; web: unduhan browser)
/// atau membagikannya.
/// Server hanya memberi datanya kepada admin (RLS).
class AdminExportScreen extends StatefulWidget {
  const AdminExportScreen({super.key});

  @override
  State<AdminExportScreen> createState() => _AdminExportScreenState();
}

class _ExportResult {
  const _ExportResult({
    required this.bytes,
    required this.baseName,
    required this.format,
    required this.tableCount,
  });

  final Uint8List bytes;
  final String baseName;
  final ExportFormat format;
  final int tableCount;

  String get fileName => '$baseName.${format.ext}';
  String get sizeLabel => bytes.length < 1024 * 1024
      ? '${(bytes.length / 1024).toStringAsFixed(1)} KB'
      : '${(bytes.length / 1024 / 1024).toStringAsFixed(2)} MB';
}

class _AdminExportScreenState extends State<AdminExportScreen> {
  static const List<int> _weekChoices = [4, 8, 12];
  static const List<SubmissionStatus?> _filterChoices = [
    null,
    SubmissionStatus.pending,
    SubmissionStatus.approved,
    SubmissionStatus.rejected,
  ];

  ExportFormat _format = ExportFormat.pdf;
  final Set<ExportSection> _sections = {
    for (final s in ExportSection.values)
      if (s.recommended) s,
  };
  int _weeksIndex = 1; // 8 minggu
  int _filterIndex = 0; // semua status
  bool _busy = false;
  bool _delivering = false;
  final _resultKey = GlobalKey();
  _ExportResult? _result;

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _stamp(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${t.year}${two(t.month)}${two(t.day)}_${two(t.hour)}${two(t.minute)}';
  }

  Future<void> _export() async {
    if (_sections.isEmpty || _busy) return;
    setState(() => _busy = true);

    try {
      // Jejak audit lebih dulu: ekspor yang tidak tercatat tidak dibuat.
      final error = await AdminStore.instance.logExport(_format.ext);
      if (!mounted) return;
      if (error != null) return _snack(error);

      final now = DateTime.now();
      final tables = AdminExportBuilder.build(
        AdminStore.instance,
        ExportOptions(
          sections: {..._sections},
          trendWeeks: _weekChoices[_weeksIndex],
          submissionFilter: _filterChoices[_filterIndex],
        ),
      );

      final Uint8List bytes = _format == ExportFormat.pdf
          ? await PdfExporter.build(tables, generatedAt: AdminFormat.long(now))
          : XlsxExporter.build(tables);

      final result = _ExportResult(
        bytes: bytes,
        baseName: 'lalang_rekap_${_stamp(now)}',
        format: _format,
        tableCount: tables
            .where((t) => _format == ExportFormat.pdf ? t.inPdf : t.inXlsx)
            .length,
      );

      if (!mounted) return;
      setState(() => _result = result);
      // Kartu hasil ada di bawah tombol, sering di luar layar HP.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final card = _resultKey.currentContext;
        if (card != null) Scrollable.ensureVisible(card, alignment: 1);
      });
    } catch (_) {
      if (mounted) _snack('Gagal membuat file. Coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deliver(Future<void> Function() action, String failure) async {
    setState(() => _delivering = true);
    try {
      await action();
    } catch (_) {
      if (mounted) _snack(failure);
    } finally {
      if (mounted) setState(() => _delivering = false);
    }
  }

  void _save(_ExportResult r) => _deliver(() async {
        final path = await FileSaver.instance.saveAs(
          name: r.baseName,
          bytes: r.bytes,
          fileExtension: r.format.ext,
          mimeType: MimeType.custom,
          customMimeType: r.format.mime,
        );
        // Android: null berarti pengguna membatalkan dialog.
        if (path != null && mounted) _snack('Berkas tersimpan');
      }, 'Berkas tidak bisa disimpan. Coba lagi.');

  void _share(_ExportResult r) => _deliver(() async {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                r.bytes,
                mimeType: r.format.mime,
                name: r.fileName,
              ),
            ],
            fileNameOverrides: [r.fileName],
            subject: r.fileName,
          ),
        );
      }, 'Berkas tidak bisa dibagikan. Coba lagi.');

  @override
  Widget build(BuildContext context) {
    final r = _result;
    final hasSensitive = _sections.any((s) => s.sensitive);

    return AdminPage(
      title: 'Ekspor Data',
      subtitle:
          'Unduh rekap data admin sebagai PDF atau Excel untuk laporan '
          'dan pengumpulan data.',
      showBack: true,
      card: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Pilih data', style: _heading),
          const SizedBox(height: 2),
          const AdminNote(
            'Yang bertanda "Disarankan" cocok untuk rekap rutin.',
          ),
          const SizedBox(height: 12),
          for (final s in ExportSection.values) ...[
            _SectionTile(
              section: s,
              selected: _sections.contains(s),
              onChanged: (v) => setState(() {
                v ? _sections.add(s) : _sections.remove(s);
                _result = null;
              }),
            ),
            if (s == ExportSection.trends && _sections.contains(s))
              _Option(
                label: 'Rentang tren',
                child: SegmentTabs(
                  labels: [for (final w in _weekChoices) '$w minggu'],
                  selected: _weeksIndex,
                  onChanged: (i) => setState(() {
                    _weeksIndex = i;
                    _result = null;
                  }),
                ),
              ),
            if (s == ExportSection.submissions && _sections.contains(s))
              _Option(
                label: 'Status pengajuan',
                child: SegmentTabs(
                  labels: const ['Semua', 'Menunggu', 'Disetujui', 'Ditolak'],
                  selected: _filterIndex,
                  onChanged: (i) => setState(() {
                    _filterIndex = i;
                    _result = null;
                  }),
                ),
              ),
          ],
          const SizedBox(height: 10),
          const Text('Format file', style: _heading),
          const SizedBox(height: 10),
          SegmentTabs(
            labels: [for (final f in ExportFormat.values) f.label],
            selected: _format.index,
            onChanged: (i) => setState(() {
              _format = ExportFormat.values[i];
              _result = null;
            }),
          ),
          const SizedBox(height: 16),
          AdminInfoBox(
            title: hasSensitive
                ? 'Berkas ini memuat data pribadi'
                : 'Tentang isi berkas',
            tone: hasSensitive ? AdminTone.warning : AdminTone.info,
            body: hasSensitive
                ? 'Data Pengguna & Mitra berisi nama dan email. Simpan '
                      'berkas dengan aman dan jangan dibagikan ke pihak '
                      'yang tidak berkepentingan.'
                : 'Nomor WhatsApp, alamat lengkap, dan kata sandi tidak '
                      'pernah disertakan. Setiap ekspor tercatat di '
                      'aktivitas admin.',
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: _busy
                ? 'Membuat file...'
                : 'Ekspor ${_format.label} (${_sections.length} data)',
            trailingIcon: Icons.description_outlined,
            isLoading: _busy,
            onPressed: _sections.isEmpty ? null : _export,
          ),
          if (_sections.isEmpty)
            const AdminFieldError(
              'Pilih minimal satu data untuk diekspor.',
              strong: false,
            ),
        ],
      ),
      children: [
        if (r != null)
          SectionCard(
            key: _resultKey,
            title: 'File siap',
            trailing: const Icon(Icons.check_circle, color: AppColors.success),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.fileName,
                  style: const TextStyle(
                    fontSize: AppText.body,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 2),
                AdminNote(
                  '${r.format.label} · ${r.sizeLabel} · '
                  '${r.tableCount} ${r.format == ExportFormat.xlsx ? 'lembar' : 'tabel'}',
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: kIsWeb ? 'Unduh berkas' : 'Simpan ke HP',
                  leadingIcon: Icons.download_outlined,
                  onPressed: _delivering ? null : () => _save(r),
                ),
                const SizedBox(height: 10),
                SecondaryButton(
                  label: 'Bagikan',
                  leadingIcon: Icons.share_outlined,
                  onPressed: _delivering ? null : () => _share(r),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

const _heading = TextStyle(
  fontSize: AppText.button,
  fontWeight: FontWeight.w800,
  color: AppColors.navy,
);

class _SectionTile extends StatelessWidget {
  const _SectionTile({
    required this.section,
    required this.selected,
    required this.onChanged,
  });

  final ExportSection section;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? AppColors.primaryLight : AppColors.fieldFill,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: InkWell(
          onTap: () => onChanged(!selected),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 10, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: selected,
                  onChanged: (v) => onChanged(v ?? false),
                  activeColor: AppColors.primary,
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              section.label,
                              style: const TextStyle(
                                fontSize: AppText.button,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                            if (section.recommended)
                              const ToneChip('Disarankan', AdminTone.success),
                            if (section.sensitive)
                              const ToneChip('Data pribadi', AdminTone.warning),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          section.description,
                          style: const TextStyle(
                            fontSize: AppText.caption,
                            height: 1.4,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(left: 12, bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.fieldFill,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: AppText.caption,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
