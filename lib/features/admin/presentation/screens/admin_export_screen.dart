import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/centered_header.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/admin_format.dart';
import '../../data/admin_models.dart';
import '../../data/admin_store.dart';
import '../../export/admin_export_builder.dart';
import '../../export/export_models.dart';
import '../../export/pdf_exporter.dart';
import '../../export/xlsx_exporter.dart';
import '../widgets/admin_widgets.dart';

/// Ekspor Data: admin memilih data penting, lalu mengunduh rekap sebagai
/// PDF atau Excel. Di web berkas langsung diunduh; di Android muncul lembar
/// bagikan (simpan ke Drive/File, kirim lewat WhatsApp, dll.).
/// TODO: implement backend — ekspor dari data sungguhan (idealnya dibuat di
/// server untuk data besar) dan batasi hanya untuk admin.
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
      // Beri kesempatan spinner tampil sebelum pekerjaan berat.
      await Future<void>.delayed(const Duration(milliseconds: 60));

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
          ? await PdfExporter.build(
              tables,
              generatedAt: AdminFormat.long(now),
            )
          : XlsxExporter.build(tables);

      final result = _ExportResult(
        bytes: bytes,
        baseName: 'lalang_rekap_${_stamp(now)}',
        format: _format,
        tableCount: tables.where((t) => _format == ExportFormat.pdf ? t.inPdf : t.inXlsx).length,
      );

      // Jejak audit: siapa pun yang mengekspor tercatat di aktivitas admin.
      AdminStore.instance.recordExport('Ekspor data (${_format.label}) dibuat.');

      if (!mounted) return;
      setState(() => _result = result);
      await _deliver(result);
    } catch (_) {
      if (mounted) _snack('Gagal membuat file. Coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deliver(_ExportResult r) async {
    try {
      if (kIsWeb) {
        await FileSaver.instance.saveFile(
          name: r.baseName,
          bytes: r.bytes,
          fileExtension: r.format.ext,
          mimeType: r.format == ExportFormat.pdf
              ? MimeType.pdf
              : MimeType.custom,
          customMimeType: r.format == ExportFormat.pdf ? null : r.format.mime,
        );
        if (mounted) _snack('${r.fileName} diunduh');
      } else {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(r.bytes, mimeType: r.format.mime, name: r.fileName),
            ],
            fileNameOverrides: [r.fileName],
            subject: r.fileName,
          ),
        );
      }
    } catch (_) {
      if (mounted) _snack('File dibuat, tetapi tidak bisa disimpan atau dibagikan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    final hasSensitive = _sections.any((s) => s.sensitive);

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Column(
        children: [
          const CenteredHeader(title: 'Ekspor Data'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              children: [
                const Text(
                  'Unduh rekap data admin sebagai PDF atau Excel untuk laporan '
                  'dan pengumpulan data.',
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Format file',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                SegmentTabs(
                  labels: [for (final f in ExportFormat.values) f.label],
                  selected: _format.index,
                  onChanged: (i) => setState(() {
                    _format = ExportFormat.values[i];
                    _result = null;
                  }),
                ),
                const SizedBox(height: 18),
                AdminCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AdminSectionHeader(
                        title: 'Pilih data',
                        subtitle: 'Yang bertanda "Disarankan" cocok untuk rekap rutin.',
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
                        if (s == ExportSection.trends &&
                            _sections.contains(s))
                          _Option(
                            label: 'Rentang tren',
                            child: SegmentTabs(
                              labels: [for (final w in _weekChoices) '$w minggu'],
                              selected: _weeksIndex,
                              onChanged: (i) => setState(() => _weeksIndex = i),
                            ),
                          ),
                        if (s == ExportSection.submissions &&
                            _sections.contains(s))
                          _Option(
                            label: 'Status pengajuan',
                            child: SegmentTabs(
                              labels: const [
                                'Semua',
                                'Menunggu',
                                'Disetujui',
                                'Ditolak',
                              ],
                              selected: _filterIndex,
                              onChanged: (i) =>
                                  setState(() => _filterIndex = i),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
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
                const SizedBox(height: 18),
                PrimaryButton(
                  label: _busy
                      ? 'Membuat file...'
                      : 'Ekspor ${_format.label} (${_sections.length} data)',
                  leadingIcon: Icons.download_outlined,
                  isLoading: _busy,
                  onPressed: _sections.isEmpty ? null : _export,
                ),
                if (_sections.isEmpty) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Pilih minimal satu data untuk diekspor.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.error),
                  ),
                ],
                if (r != null) ...[
                  const SizedBox(height: 16),
                  AdminCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.check_circle,
                                color: AppColors.success, size: 22),
                            SizedBox(width: 8),
                            Text(
                              'File siap',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          r.fileName,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${r.format.label} · ${r.sizeLabel} · '
                          '${r.tableCount} ${r.format == ExportFormat.xlsx ? 'lembar' : 'tabel'}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        PrimaryOutlineButton(
                          label: kIsWeb ? 'Unduh lagi' : 'Bagikan / simpan lagi',
                          onPressed: () => _deliver(r),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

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
    return InkWell(
      onTap: () => onChanged(!selected),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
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
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        if (section.recommended)
                          const StatusPill(
                            text: 'Disarankan',
                            color: AppColors.success,
                            background: AppColors.successLight,
                          ),
                        if (section.sensitive)
                          const StatusPill(
                            text: 'Data pribadi',
                            color: AppColors.warning,
                            background: AppColors.warningLight,
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      section.description,
                      style: const TextStyle(
                        fontSize: 12.5,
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
              fontSize: 12.5,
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
