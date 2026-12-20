import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/services/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/neu.dart';

const _days = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];

/// Grafik garis lembut 7 hari terakhir di dalam panel cekung. Role dengan akses
/// uang melihat nominal penjualan, Staf melihat jumlah unit keluar.
class WeeklyChart extends StatelessWidget {
  const WeeklyChart({super.key, required this.store, required this.money});
  final AppStore store;
  final bool money;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final now = DateTime.now();
    final days = [for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i)];
    final values = [
      for (final d in days)
        store.logs.where((l) => l.direction == 'OUT' && sameDay(l.createdAt, d)).fold<int>(0, (a, l) => a + (money ? l.total : l.quantity)).toDouble(),
    ];
    final total = values.fold<double>(0, (a, v) => a + v).round();
    return NeuBox(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(money ? 'Penjualan 7 hari' : 'Unit keluar 7 hari', style: hkText(context, size: 13, muted: true)),
          const SizedBox(height: 4),
          Text(money ? rp(total) : '$total unit', style: hkText(context, size: 24, weight: FontWeight.w700)),
          const SizedBox(height: 16),
          NeuBox(
            inset: true,
            radius: 16,
            padding: const EdgeInsets.fromLTRB(12, 18, 12, 10),
            child: SizedBox(
              height: 170,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (_, t, __) => CustomPaint(
                  size: Size.infinite,
                  painter: _LinePainter(values, [for (final d in days) _days[d.weekday % 7]], t, c),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.values, this.labels, this.t, this.c);
  final List<double> values;
  final List<String> labels;
  final double t;
  final HkColors c;

  @override
  void paint(Canvas canvas, Size size) {
    const labelH = 22.0;
    final h = size.height - labelH;
    final maxV = math.max(1.0, values.reduce(math.max));
    final dx = size.width / (values.length - 1);
    final pts = [
      for (var i = 0; i < values.length; i++) Offset(i * dx, h - 10 - (values[i] / maxV) * (h - 24) * t),
    ];

    // Garis bantu horizontal tipis.
    final grid = Paint()
      ..color = c.line.withAlpha(120)
      ..strokeWidth = 1;
    for (var g = 0; g < 3; g++) {
      final y = 10 + g * (h - 20) / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    // Kurva halus (Catmull-Rom → Bezier).
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i == 0 ? pts[i] : pts[i - 1];
      final p1 = pts[i], p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : p2;
      path.cubicTo(
        p1.dx + (p2.dx - p0.dx) / 6, p1.dy + (p2.dy - p0.dy) / 6,
        p2.dx - (p3.dx - p1.dx) / 6, p2.dy - (p3.dy - p1.dy) / 6,
        p2.dx, p2.dy,
      );
    }

    final area = Path.from(path)
      ..lineTo(pts.last.dx, h)
      ..lineTo(pts.first.dx, h)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.primary.withAlpha(90), c.primary.withAlpha(0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, h)),
    );

    // Bayangan lembut di bawah garis lalu garis utama.
    canvas.drawPath(
      path.shift(const Offset(0, 4)),
      Paint()
        ..color = c.dark.withAlpha(140)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = c.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );

    // Titik timbul; hari ini disorot.
    for (var i = 0; i < pts.length; i++) {
      final today = i == pts.length - 1;
      final r = today ? 7.0 : 5.0;
      canvas.drawCircle(pts[i] + const Offset(2, 2), r, Paint()..color = c.dark..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      canvas.drawCircle(pts[i], r, Paint()..color = c.bg);
      canvas.drawCircle(pts[i], r - 2.5, Paint()..color = today ? c.primary : c.primary.withAlpha(150));

      final tp = TextPainter(
        text: TextSpan(text: labels[i], style: TextStyle(fontSize: 11, color: today ? c.primary : c.muted, fontWeight: today ? FontWeight.w700 : FontWeight.w400)),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = (pts[i].dx - tp.width / 2).clamp(0.0, size.width - tp.width);
      tp.paint(canvas, Offset(x, size.height - tp.height));
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.t != t || old.values != values || old.c != c;
}

/// Cincin metode pembayaran: lintasan cekung dengan segmen membulat yang
/// diberi jarak, inti tengah timbul.
class PaymentDonut extends StatelessWidget {
  const PaymentDonut({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final colors = [c.primary, c.ok, c.warn, c.second, c.bad];
    final counts = <String, int>{};
    for (final t in store.transactions) {
      counts[t.paymentMethod] = (counts[t.paymentMethod] ?? 0) + 1;
    }
    final entries = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold<int>(0, (a, e) => a + e.value);
    return NeuBox(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Metode pembayaran', style: hkText(context, size: 13, muted: true)),
          const SizedBox(height: 4),
          Text('$total transaksi', style: hkText(context, size: 24, weight: FontWeight.w700)),
          const SizedBox(height: 16),
          SizedBox(
            height: 198,
            child: total == 0
                ? Center(child: Text('Belum ada transaksi', style: hkText(context, muted: true)))
                : Row(
                    children: [
                      AspectRatio(
                        aspectRatio: 1,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 900),
                          curve: Curves.easeOutCubic,
                          builder: (_, t, __) => Stack(
                            alignment: Alignment.center,
                            children: [
                              CustomPaint(size: Size.infinite, painter: _RingPainter([for (final e in entries) e.value / total], colors, c, t)),
                              FractionallySizedBox(
                                widthFactor: .46,
                                heightFactor: .46,
                                child: NeuBox(
                                  radius: 100,
                                  padding: EdgeInsets.zero,
                                  child: Center(
                                    child: Text('${(entries.first.value * 100 / total).round()}%',
                                        style: hkText(context, size: 16, weight: FontWeight.w700, color: colors[0])),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < entries.length; i++)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(color: colors[i % colors.length], shape: BoxShape.circle),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text(entries[i].key, overflow: TextOverflow.ellipsis, style: hkText(context, size: 13))),
                                    Text('${entries[i].value}', style: hkText(context, size: 13, weight: FontWeight.w600)),
                                  ],
                                ),
                              ),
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

class _RingPainter extends CustomPainter {
  _RingPainter(this.parts, this.colors, this.c, this.t);
  final List<double> parts;
  final List<Color> colors;
  final HkColors c;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final center = size.center(Offset.zero);
    const stroke = 16.0;
    final rect = Rect.fromCenter(center: center, width: s - stroke - 8, height: s - stroke - 8);

    // Lintasan cekung: bayangan gelap atas-kiri, terang bawah-kanan.
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 6;
    canvas.drawArc(rect.shift(const Offset(-1.5, -1.5)), 0, math.pi * 2, false, track..color = c.dark);
    canvas.drawArc(rect.shift(const Offset(1.5, 1.5)), 0, math.pi * 2, false, track..color = c.light);
    canvas.drawArc(rect, 0, math.pi * 2, false, track..color = c.bg);

    final seg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    const gap = .14; // radian
    var start = -math.pi / 2;
    for (var i = 0; i < parts.length; i++) {
      final sweep = parts[i] * math.pi * 2 * t;
      final draw = parts.length > 1 ? math.max(0.01, sweep - gap) : sweep;
      canvas.drawArc(rect, start + (parts.length > 1 ? gap / 2 : 0), draw, false, seg..color = colors[i % colors.length]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.t != t || old.c != c;
}
