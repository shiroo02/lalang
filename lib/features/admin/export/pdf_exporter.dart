import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'export_models.dart';

/// Membuat dokumen PDF (A4 mendatar) dari tabel ekspor.
class PdfExporter {
  PdfExporter._();

  static const Map<String, String> _replacements = {
    '–': '-',
    '—': '-',
    '·': '-',
    '“': '"',
    '”': '"',
    '‘': "'",
    '’': "'",
    '★': '*',
    '≤': '<=',
    '≥': '>=',
    '…': '...',
    '›': '>',
    '‹': '<',
    '▲': '+',
    '▼': '-',
  };

  /// Font bawaan PDF hanya memuat huruf Latin; ganti simbol khusus.
  static String _safe(String s) {
    final b = StringBuffer();
    for (final rune in s.runes) {
      final ch = String.fromCharCode(rune);
      final mapped = _replacements[ch];
      if (mapped != null) {
        b.write(mapped);
      } else if (rune < 256) {
        b.write(ch);
      } else {
        b.write('?');
      }
    }
    return b.toString();
  }

  static Future<Uint8List> build(
    List<ExportTable> tables, {
    required String generatedAt,
  }) async {
    final tablesForPdf = [for (final t in tables) if (t.inPdf) t];

    final blue = PdfColor.fromHex('#0066FF');
    final grey = PdfColor.fromHex('#5B6B85');
    final line = PdfColor.fromHex('#D7DEEA');
    final band = PdfColor.fromHex('#F4F7FB');

    pw.Widget cell(String text, {bool header = false, bool shaded = false}) {
      return pw.Container(
        color: header ? blue : (shaded ? band : null),
        padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4),
        child: pw.Text(
          _safe(text),
          style: pw.TextStyle(
            fontSize: 7.5,
            fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
            color: header ? PdfColors.white : PdfColors.black,
          ),
        ),
      );
    }

    pw.Widget table(ExportTable t) {
      final flex = t.flex ?? List<int>.filled(t.headers.length, 1);
      return pw.Table(
        border: pw.TableBorder.all(color: line, width: 0.4),
        columnWidths: {
          for (var i = 0; i < t.headers.length; i++)
            i: pw.FlexColumnWidth(flex[i].toDouble()),
        },
        children: [
          pw.TableRow(
            repeat: true,
            children: [for (final h in t.headers) cell(h, header: true)],
          ),
          for (var r = 0; r < t.rows.length; r++)
            pw.TableRow(
              children: [
                for (final v in t.rows[r]) cell('$v', shaded: r.isOdd),
              ],
            ),
        ],
      );
    }

    final doc = pw.Document(
      title: 'Lalang Admin - Rekap Data',
      author: 'Lalang Admin',
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        footer: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Lalang Admin - dokumen internal',
              style: pw.TextStyle(fontSize: 7, color: grey),
            ),
            pw.Text(
              'Halaman ${ctx.pageNumber} dari ${ctx.pagesCount}',
              style: pw.TextStyle(fontSize: 7, color: grey),
            ),
          ],
        ),
        build: (ctx) => [
          pw.Text(
            'Lalang Admin - Rekap Data',
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
              color: blue,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            _safe('Dibuat: $generatedAt  |  Data contoh (prototipe)'),
            style: pw.TextStyle(fontSize: 9, color: grey),
          ),
          pw.SizedBox(height: 14),
          for (final t in tablesForPdf) ...[
            pw.Text(
              _safe(t.title),
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            if (t.note != null) ...[
              pw.SizedBox(height: 2),
              pw.Text(
                _safe(t.note!),
                style: pw.TextStyle(fontSize: 8, color: grey),
              ),
            ],
            pw.SizedBox(height: 6),
            table(t),
            pw.SizedBox(height: 18),
          ],
        ],
      ),
    );

    return doc.save();
  }
}
