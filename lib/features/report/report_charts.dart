import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/neu.dart';
import '../../models/stock_log.dart';

String _p2(int n) => n.toString().padLeft(2, '0');

/// Satu kolom pada grafik arus barang.
class FlowBucket {
  FlowBucket(this.label, this.title);
  final String label; // label di sumbu
  final String title; // keterangan saat kolom dipilih
  int inValue = 0, outValue = 0;
}

/// Membagi catatan stok ke kolom: per 3 jam untuk satu hari, selain itu per
/// hari (atau gabungan beberapa hari bila rentang panjang, maksimal 24 kolom).
List<FlowBucket> buildBuckets(List<StockLog> logs, DateTimeRange r) {
  final start = startOfDay(r.start);
  final end = startOfDay(r.end);
  final days = (end.difference(start).inHours / 24).round() + 1;
  final out = <FlowBucket>[];

  if (days <= 1) {
    for (var h = 0; h < 24; h += 3) {
      out.add(FlowBucket('$h', '${fmtDate(start)} · ${_p2(h)}.00-${_p2(h + 2)}.59'));
    }
    for (final l in logs) {
      final b = out[(l.createdAt.hour ~/ 3).clamp(0, out.length - 1).toInt()];
      if (l.direction == 'IN') {
        b.inValue += l.total;
      } else {
        b.outValue += l.total;
      }
    }
    return out;
  }

  final size = (days / 24).ceil();
  final n = (days / size).ceil();
  for (var i = 0; i < n; i++) {
    final d0 = DateTime(start.year, start.month, start.day + i * size);
    final last = math.min(days - 1, i * size + size - 1);
    final d1 = DateTime(start.year, start.month, start.day + last);
    out.add(FlowBucket(size == 1 ? '${d0.day}' : '${d0.day}/${d0.month}', size == 1 ? fmtDate(d0) : '${fmtDate(d0)} - ${fmtDate(d1)}'));
  }
  for (final l in logs) {
    final off = (startOfDay(l.createdAt).difference(start).inHours / 24).round();
    final b = out[(off ~/ size).clamp(0, n - 1).toInt()];
    if (l.direction == 'IN') {
      b.inValue += l.total;
    } else {
      b.outValue += l.total;
    }
  }
  return out;
}

/// Grafik "tabung": tiap kolom adalah tabung cekung. Barang masuk mengisi dari
/// garis tengah ke atas, barang keluar ke bawah. Ketuk kolom untuk melihat nilainya.
class FlowChart extends StatefulWidget {
  const FlowChart({super.key, required this.buckets, required this.focusIn});
  final List<FlowBucket> buckets;
  final bool focusIn; // true: masuk disorot, false: keluar disorot

  @override
  State<FlowChart> createState() => _FlowChartState();
}

class _FlowChartState extends State<FlowChart> {
  int? _sel;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final b = widget.buckets;
    final sel = (_sel ?? b.length - 1).clamp(0, b.length - 1).toInt();
    final cur = b[sel];
    final sig = Object.hashAll([b.length, for (final x in b) ...[x.inValue, x.outValue]]);

    Widget legend(Color color, String label, int v) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5))),
            const SizedBox(width: 6),
            Text('$label ${rp(v)}', style: hkText(context, size: 12.5, weight: FontWeight.w600)),
          ],
        );

    return NeuBox(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Arus barang', style: hkText(context, size: 13, muted: true)),
          const SizedBox(height: 4),
          Text(cur.title, style: hkText(context, size: 17, weight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(spacing: 16, runSpacing: 6, children: [legend(c.primary, 'Masuk', cur.inValue), legend(c.warn, 'Keluar', cur.outValue)]),
          const SizedBox(height: 14),
          NeuBox(
            inset: true,
            radius: 16,
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
            child: SizedBox(
              height: 210,
              child: LayoutBuilder(
                builder: (_, box) => GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => setState(() => _sel = (d.localPosition.dx / (box.maxWidth / b.length)).floor().clamp(0, b.length - 1).toInt()),
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(sig),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (_, t, __) => CustomPaint(size: Size.infinite, painter: _FlowPainter(b, t, sel, widget.focusIn, c)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlowPainter extends CustomPainter {
  _FlowPainter(this.buckets, this.t, this.selected, this.focusIn, this.c);
  final List<FlowBucket> buckets;
  final double t;
  final int selected;
  final bool focusIn;
  final HkColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const labelH = 22.0;
    final h = size.height - labelH;
    final mid = h / 2;
    final n = buckets.length;
    final slot = size.width / n;
    final bw = math.min(22.0, slot * .62);
    final half = mid - 8;
    var maxV = 1.0;
    for (final b in buckets) {
      maxV = math.max(maxV, math.max(b.inValue, b.outValue).toDouble());
    }

    // Tabung cekung.
    final trough = Paint()..color = Color.lerp(c.bg, c.dark, .55)!;
    for (var i = 0; i < n; i++) {
      final cx = slot * (i + .5);
      final tube = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, mid), width: bw + 6, height: h - 2), Radius.circular((bw + 6) / 2));
      canvas.drawRRect(tube, trough);
      if (i == selected) {
        canvas.drawRRect(
          tube,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = c.primary.withAlpha(170),
        );
      }
    }
    canvas.drawLine(Offset(0, mid), Offset(size.width, mid), Paint()..color = c.line..strokeWidth = 1);

    // Isi tabung.
    final inA = focusIn ? 255 : 110;
    final outA = focusIn ? 110 : 255;
    for (var i = 0; i < n; i++) {
      final cx = slot * (i + .5);
      final inH = buckets[i].inValue / maxV * half * t;
      final outH = buckets[i].outValue / maxV * half * t;
      if (inH > 0.5) {
        canvas.drawRRect(RRect.fromLTRBR(cx - bw / 2, mid - 2 - inH, cx + bw / 2, mid - 2, Radius.circular(bw / 2)), Paint()..color = c.primary.withAlpha(inA));
      }
      if (outH > 0.5) {
        canvas.drawRRect(RRect.fromLTRBR(cx - bw / 2, mid + 2, cx + bw / 2, mid + 2 + outH, Radius.circular(bw / 2)), Paint()..color = c.warn.withAlpha(outA));
      }
    }

    // Label sumbu.
    final step = math.max(1, (n / 7).ceil());
    for (var i = 0; i < n; i += step) {
      final on = i == selected;
      final tp = TextPainter(
        text: TextSpan(text: buckets[i].label, style: TextStyle(fontSize: 11, color: on ? c.primary : c.muted, fontWeight: on ? FontWeight.w700 : FontWeight.w400)),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = (slot * (i + .5) - tp.width / 2).clamp(0.0, size.width - tp.width).toDouble();
      tp.paint(canvas, Offset(x, size.height - tp.height));
    }
  }

  @override
  bool shouldRepaint(_FlowPainter old) => old.t != t || old.selected != selected || old.focusIn != focusIn || old.c != c || old.buckets != buckets;
}

/// Komposisi nilai menurut sumber (Restock, Buyback, Cash, ...) sebagai bilah
/// bersekat di dalam lintasan cekung.
class SourceBreakdown extends StatelessWidget {
  const SourceBreakdown({super.key, required this.logs, required this.title});
  final List<StockLog> logs;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final colors = [c.primary, c.ok, c.warn, c.second, c.bad];
    final totals = <String, int>{}, counts = <String, int>{};
    for (final l in logs) {
      totals[l.source] = (totals[l.source] ?? 0) + l.total;
      counts[l.source] = (counts[l.source] ?? 0) + 1;
    }
    final entries = totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final sum = entries.fold<int>(0, (a, e) => a + e.value);

    return NeuBox(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: hkText(context, size: 13, muted: true)),
          const SizedBox(height: 4),
          Text('Menurut sumber', style: hkText(context, size: 17, weight: FontWeight.w700)),
          const SizedBox(height: 16),
          if (sum == 0)
            const EmptyNote('Belum ada data.')
          else ...[
            NeuBox(
              inset: true,
              radius: 16,
              padding: const EdgeInsets.all(6),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                builder: (_, t, __) => SizedBox(
                  height: 24,
                  child: Row(
                    children: [
                      for (var i = 0; i < entries.length; i++)
                        Expanded(
                          flex: math.max(1, entries[i].value * 1000 ~/ sum),
                          child: Padding(
                            padding: EdgeInsets.only(right: i == entries.length - 1 ? 0 : 3),
                            child: FractionallySizedBox(
                              widthFactor: t,
                              alignment: Alignment.centerLeft,
                              child: DecoratedBox(decoration: BoxDecoration(color: colors[i % colors.length], borderRadius: BorderRadius.circular(12))),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < entries.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: colors[i % colors.length], shape: BoxShape.circle)),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${entries[i].key} · ${counts[entries[i].key]}x', overflow: TextOverflow.ellipsis, style: hkText(context, size: 13.5))),
                    Text('${(entries[i].value * 100 / sum).round()}%', style: hkText(context, size: 12.5, muted: true)),
                    const SizedBox(width: 10),
                    Text(rp(entries[i].value), style: hkText(context, size: 13.5, weight: FontWeight.w700)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Lima barang dengan nilai terbesar, tiap baris punya bilah kapsul.
class TopItems extends StatelessWidget {
  const TopItems({super.key, required this.logs, required this.title});
  final List<StockLog> logs;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final totals = <String, int>{}, qtys = <String, int>{};
    for (final l in logs) {
      totals[l.itemName] = (totals[l.itemName] ?? 0) + l.total;
      qtys[l.itemName] = (qtys[l.itemName] ?? 0) + l.quantity;
    }
    final top = (totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).take(5).toList();
    final maxV = top.isEmpty ? 1 : math.max(1, top.first.value);
    final onPrimary = Theme.of(context).brightness == Brightness.dark ? const Color(0xFF0B1220) : Colors.white;

    return NeuBox(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: hkText(context, size: 13, muted: true)),
          const SizedBox(height: 4),
          Text('Barang teratas', style: hkText(context, size: 17, weight: FontWeight.w700)),
          const SizedBox(height: 14),
          if (top.isEmpty)
            const EmptyNote('Belum ada data.')
          else
            for (final (i, e) in top.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: i == 0 ? c.primary : c.line, shape: BoxShape.circle),
                      child: Text('${i + 1}', style: TextStyle(color: i == 0 ? onPrimary : c.muted, fontSize: 12.5, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: hkText(context, size: 14, weight: FontWeight.w600))),
                              const SizedBox(width: 8),
                              Text(rp(e.value), style: hkText(context, size: 13.5, weight: FontWeight.w700)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          NeuBox(
                            inset: true,
                            radius: 8,
                            padding: const EdgeInsets.all(3),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: Duration(milliseconds: 600 + i * 120),
                              curve: Curves.easeOutCubic,
                              builder: (_, t, __) => SizedBox(
                                height: 8,
                                child: FractionallySizedBox(
                                  widthFactor: math.max(0.04, e.value / maxV * t).clamp(0.0, 1.0).toDouble(),
                                  alignment: Alignment.centerLeft,
                                  child: DecoratedBox(decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(5))),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text('${qtys[e.key]} pcs', style: hkText(context, size: 11.5, muted: true)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
