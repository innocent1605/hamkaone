import 'dart:io' show File, Platform;

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb, Uint8List;
import 'package:pdf/widgets.dart' as pw;

import '../../models/stock_log.dart';
import '../utils/format.dart';

/// Export laporan ke PDF dan Excel, lalu simpan lewat File Picker bawaan OS.
class ExportService {
  static const _head = ['Tanggal', 'Item', 'Sumber', 'Jumlah', 'Harga satuan', 'Total'];

  static Future<String?> savePdf(String title, List<StockLog> logs) async {
    final doc = pw.Document();
    final total = logs.fold<int>(0, (a, l) => a + l.total);
    doc.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            'HAMKA SIGNAL Ciporang - dicetak ${fmtDateTime(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: _head,
            data: [
              for (final l in logs)
                [
                  fmtDate(l.createdAt),
                  l.itemName,
                  l.source,
                  '${l.quantity}',
                  rp(l.price),
                  rp(l.total),
                ],
            ],
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            'Total: ${rp(total)}',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
    return _save('${_slug(title)}.pdf', await doc.save());
  }

  static Future<String?> saveExcel(String title, List<StockLog> logs) async {
    final book = Excel.createExcel();
    final sheet = book['Sheet1'];
    sheet.appendRow([for (final h in _head) TextCellValue(h)]);
    for (final l in logs) {
      sheet.appendRow([
        TextCellValue(fmtDate(l.createdAt)),
        TextCellValue(l.itemName),
        TextCellValue(l.source),
        IntCellValue(l.quantity),
        IntCellValue(l.price),
        IntCellValue(l.total),
      ]);
    }
    final bytes = book.encode();
    if (bytes == null) return null;
    return _save('${_slug(title)}.xlsx', Uint8List.fromList(bytes));
  }

  static String _slug(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');

  /// Web & Android/iOS menulis berkas lewat bytes; desktop hanya mengembalikan Uri,
  /// jadi berkasnya ditulis manual.
  static Future<String?> _save(String fileName, Uint8List bytes) async {
    final uri = await FilePicker.saveFile(
      dialogTitle: 'Simpan laporan',
      fileName: fileName,
      bytes: bytes,
    );
    if (uri == null) return null;
    if (!kIsWeb && !(Platform.isAndroid || Platform.isIOS)) {
      await File.fromUri(uri).writeAsBytes(bytes);
    }
    return kIsWeb ? uri.toString() : uri.toFilePath();
  }
}