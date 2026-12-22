import 'dart:math' as math;
import 'dart:typed_data';

import 'package:excel_plus/excel_plus.dart';

import 'export_models.dart';

/// Membuat berkas Excel (.xlsx): satu lembar per tabel, baris pertama = judul
/// kolom (siap difilter / dijadikan pivot). Angka tetap tersimpan sebagai angka.
class XlsxExporter {
  XlsxExporter._();

  /// Nama lembar Excel: maks. 31 karakter dan tanpa  [ ] : * ? / \
  static String _sheetName(String raw, Set<String> used) {
    var name = raw.replaceAll(RegExp(r'[\[\]:*?/\\]'), ' ').trim();
    if (name.isEmpty) name = 'Data';
    if (name.length > 31) name = name.substring(0, 31);
    var candidate = name;
    var n = 2;
    while (used.contains(candidate)) {
      final suffix = ' $n';
      candidate = name.substring(0, math.min(name.length, 31 - suffix.length)) + suffix;
      n++;
    }
    used.add(candidate);
    return candidate;
  }

  static CellValue _value(Object v) {
    if (v is int) return IntCellValue(v);
    if (v is double) return DoubleCellValue(v);
    return TextCellValue('$v');
  }

  static Uint8List build(List<ExportTable> tables) {
    final list = [for (final t in tables) if (t.inXlsx) t];
    final excel = Excel.createExcel();
    final used = <String>{};

    final headerStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.white,
      backgroundColorHex: ExcelColor.fromHexString('#0066FF'),
    );

    var first = true;
    for (final t in list) {
      final name = _sheetName(t.name, used);
      if (first) {
        excel.rename('Sheet1', name);
        first = false;
      }
      final sheet = excel[name];

      for (var c = 0; c < t.headers.length; c++) {
        sheet.updateCell(
          CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0),
          TextCellValue(t.headers[c]),
          cellStyle: headerStyle,
        );
      }

      final widths = [for (final h in t.headers) h.length + 2];
      for (var r = 0; r < t.rows.length; r++) {
        for (var c = 0; c < t.rows[r].length; c++) {
          final v = t.rows[r][c];
          sheet.updateCell(
            CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r + 1),
            _value(v),
          );
          if (c < widths.length) {
            widths[c] = math.max(widths[c], '$v'.length + 2);
          }
        }
      }

      if (t.note != null) {
        sheet.updateCell(
          CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: t.rows.length + 2),
          TextCellValue('Catatan: ${t.note}'),
        );
      }

      for (var c = 0; c < widths.length; c++) {
        sheet.setColumnWidth(c, math.min(widths[c], 60).toDouble());
      }
    }

    final bytes = excel.save();
    if (bytes == null) {
      throw StateError('Gagal membuat berkas Excel.');
    }
    return Uint8List.fromList(bytes);
  }
}
