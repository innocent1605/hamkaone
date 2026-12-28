import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/app_store.dart';
import '../../core/services/export_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/anim.dart';
import '../../core/widgets/neu.dart';
import '../../models/stock_log.dart';
import 'report_charts.dart';

/// Laporan barang masuk dan keluar: ringkasan, grafik arus barang, komposisi
/// sumber, barang teratas, daftar catatan, dan export PDF/Excel.
class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  static const _ranges = ['Hari ini', '7 hari', 'Bulan ini', 'Custom'];
  static const _cap = 8;
  bool _in = true;
  bool _all = false;
  String _range = 'Hari ini';
  DateTimeRange? _custom;

  DateTimeRange _resolve() {
    final now = DateTime.now();
    final today = startOfDay(now);
    return switch (_range) {
      '7 hari' => DateTimeRange(start: DateTime(now.year, now.month, now.day - 6), end: endOfDay(now)),
      'Bulan ini' => DateTimeRange(start: DateTime(now.year, now.month, 1), end: endOfDay(now)),
      'Custom' => _custom == null ? DateTimeRange(start: today, end: endOfDay(now)) : DateTimeRange(start: startOfDay(_custom!.start), end: endOfDay(_custom!.end)),
      _ => DateTimeRange(start: today, end: endOfDay(now)),
    };
  }

  bool _within(StockLog l, DateTimeRange r) => !l.createdAt.isBefore(r.start) && !l.createdAt.isAfter(r.end);

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(context: context, firstDate: DateTime(now.year - 2), lastDate: now, initialDateRange: _custom);
    if (picked == null || !mounted) return;
    setState(() {
      _custom = picked;
      _range = 'Custom';
      _all = false;
    });
  }

  Future<void> _export(bool pdf) async {
    final r = _resolve();
    final dir = _in ? 'IN' : 'OUT';
    final rows = context.read<AppStore>().logs.where((l) => l.direction == dir && _within(l, r)).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final title = 'Laporan Barang ${_in ? 'Masuk' : 'Keluar'}';
    try {
      final path = pdf ? await ExportService.savePdf(title, rows) : await ExportService.saveExcel(title, rows);
      if (!mounted) return;
      toast(context, path == null ? 'Export dibatalkan' : 'Tersimpan di $path');
    } catch (e) {
      if (!mounted) return;
      toast(context, 'Export gagal: $e');
    }
  }

  Widget _delta(int cur, int prev) {
    if (prev == 0) return cur == 0 ? const SizedBox.shrink() : const Tag('Baru', kind: TagKind.second);
    final p = ((cur - prev) * 100 / prev).round();
    return Tag('${p >= 0 ? '+' : ''}$p% vs periode lalu', kind: p >= 0 ? TagKind.ok : TagKind.bad);
  }

  Widget _mini(String label, String value) => Expanded(
        child: NeuBox(
          inset: true,
          radius: 14,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: hkText(context, size: 12, muted: true)),
              const SizedBox(height: 3),
              FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: hkText(context, size: 15, weight: FontWeight.w700))),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final store = context.watch<AppStore>();
    final desktop = context.isDesktop;
    final r = _resolve();
    final days = (startOfDay(r.end).difference(startOfDay(r.start)).inHours / 24).round() + 1;
    final prev = DateTimeRange(
      start: DateTime(r.start.year, r.start.month, r.start.day - days),
      end: endOfDay(DateTime(r.start.year, r.start.month, r.start.day - 1)),
    );
    final dir = _in ? 'IN' : 'OUT';
    final all = store.logs.where((l) => _within(l, r)).toList();
    final rows = all.where((l) => l.direction == dir).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final total = rows.fold<int>(0, (a, l) => a + l.total);
    final units = rows.fold<int>(0, (a, l) => a + l.quantity);
    final prevTotal = store.logs.where((l) => l.direction == dir && _within(l, prev)).fold<int>(0, (a, l) => a + l.total);
    final biggest = rows.fold<int>(0, (a, l) => l.total > a ? l.total : a);
    final shown = _all ? rows : rows.take(_cap).toList();
    final word = _in ? 'masuk' : 'keluar';

    final source = SourceBreakdown(logs: rows, title: 'Barang $word');
    final top = TopItems(logs: rows, title: 'Barang $word');

    return hkPage(context, [
      const PageHeader(title: 'Laporan'),
      Row(
        children: [
          Expanded(child: HkChip('Barang Masuk', selected: _in, onTap: () => setState(() { _in = true; _all = false; }))),
          const SizedBox(width: 12),
          Expanded(child: HkChip('Barang Keluar', selected: !_in, onTap: () => setState(() { _in = false; _all = false; }))),
        ],
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
        child: Row(
          children: [
            for (final x in _ranges)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: HkChip(
                  x == 'Custom' && _custom != null && _range == 'Custom' ? '${fmtDate(_custom!.start)} - ${fmtDate(_custom!.end)}' : x,
                  selected: x == _range,
                  onTap: x == 'Custom' ? _pickRange : () => setState(() { _range = x; _all = false; }),
                ),
              ),
          ],
        ),
      ),
      NeuBox(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Total barang $word', style: hkText(context, size: 13, muted: true))),
                _delta(total, prevTotal),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: CountUpText(rp(total), style: hkText(context, size: 32, weight: FontWeight.w800, color: c.primary))),
            Text('${rows.length} catatan · $units unit', style: hkText(context, size: 12.5, muted: true)),
            const SizedBox(height: 16),
            Row(
              children: [
                _mini('Rata-rata per hari', rp(total ~/ days)),
                const SizedBox(width: 12),
                _mini('Catatan terbesar', rp(biggest)),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      FlowChart(buckets: buildBuckets(all, r), focusIn: _in),
      const SizedBox(height: 14),
      if (desktop)
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: source), const SizedBox(width: 14), Expanded(child: top)])
      else ...[
        source,
        const SizedBox(height: 14),
        top,
      ],
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(child: SoftButton('Export PDF', icon: Icons.picture_as_pdf_outlined, onPressed: () => _export(true))),
          const SizedBox(width: 12),
          Expanded(child: SoftButton('Export Excel', icon: Icons.table_chart_outlined, onPressed: () => _export(false))),
        ],
      ),
      const SectionTitle('Catatan'),
      if (rows.isEmpty)
        const EmptyNote('Tidak ada data pada rentang ini.')
      else ...[
        NeuBox(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          child: Column(children: [for (final l in shown) _LogRow(l, desktop: desktop)]),
        ),
        if (!_all && rows.length > _cap) ...[
          const SizedBox(height: 12),
          SoftButton('Tampilkan ${rows.length - _cap} lainnya', icon: Icons.expand_more, onPressed: () => setState(() => _all = true)),
        ],
      ],
    ]);
  }
}

/// Mobile: dua baris per catatan. Desktop: kolom tabel.
class _LogRow extends StatelessWidget {
  const _LogRow(this.l, {required this.desktop});
  final StockLog l;
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final bold = hkText(context, size: 14.5, weight: FontWeight.w600);
    final muted = hkText(context, size: 13, muted: true);
    final bar = Container(width: 4, height: 34, margin: const EdgeInsets.only(right: 12), decoration: BoxDecoration(color: l.direction == 'IN' ? c.primary : c.warn, borderRadius: BorderRadius.circular(2)));
    final child = desktop
        ? Row(
            children: [
              bar,
              Expanded(flex: 2, child: Text(fmtDate(l.createdAt), style: muted)),
              Expanded(flex: 5, child: Text(l.itemName, style: bold)),
              Expanded(flex: 2, child: Text(l.source, style: muted)),
              Expanded(flex: 1, child: Text('${l.quantity} pcs', style: muted)),
              Expanded(flex: 2, child: Text(rp(l.price), textAlign: TextAlign.right, style: muted)),
              Expanded(flex: 2, child: Text(rp(l.total), textAlign: TextAlign.right, style: bold)),
            ],
          )
        : Row(
            children: [
              bar,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.itemName, style: bold),
                    const SizedBox(height: 3),
                    Text('${fmtDate(l.createdAt)} · ${l.source}${l.quantity > 1 ? ' · ${l.quantity} pcs' : ''}', style: muted),
                  ],
                ),
              ),
              Text(rp(l.total), style: bold),
            ],
          );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
      child: child,
    );
  }
}

// Dokumentasi: Halaman laporan keuangan dan grafik ringkasan
