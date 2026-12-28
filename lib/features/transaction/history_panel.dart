import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/tx_lines.dart';
import '../../core/widgets/anim.dart';
import '../../core/widgets/neu.dart';
import '../../models/transaction.dart';

/// Halaman Riwayat untuk Owner (menu bawah).
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) => hkPage(context, const [PageHeader(title: 'Riwayat transaksi'), HistoryPanel()]);
}

String _time(DateTime d) => '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';

/// Riwayat berbentuk lini masa: dikelompokkan per hari, tiap transaksi bisa
/// dibuka untuk melihat rincian barangnya.
class HistoryPanel extends StatefulWidget {
  const HistoryPanel({super.key});

  @override
  State<HistoryPanel> createState() => _HistoryPanelState();
}

class _HistoryPanelState extends State<HistoryPanel> {
  static const _types = ['Semua', 'Penjualan', 'Buyback', 'Cash', 'Kredivo', 'SPayLater'];
  static const _dates = ['Semua tanggal', 'Hari ini', '7 hari'];
  String _type = 'Semua', _date = 'Semua tanggal';

  bool _match(Transaction t) {
    final typeOk = switch (_type) {
      'Semua' => true,
      'Penjualan' => !t.isBuyback,
      'Buyback' => t.isBuyback,
      _ => !t.isBuyback && t.paymentMethod == _type,
    };
    final now = DateTime.now();
    final dateOk = switch (_date) {
      'Hari ini' => sameDay(t.createdAt, now),
      '7 hari' => !t.createdAt.isBefore(startOfDay(DateTime(now.year, now.month, now.day - 6))),
      _ => true,
    };
    return typeOk && dateOk;
  }

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    if (sameDay(d, now)) return 'Hari ini';
    if (sameDay(d, DateTime(now.year, now.month, now.day - 1))) return 'Kemarin';
    return fmtDate(d);
  }

  Widget _chips(List<String> items, String current, ValueChanged<String> onTap) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(children: [for (final x in items) Padding(padding: const EdgeInsets.only(right: 10), child: HkChip(x, selected: x == current, onTap: () => onTap(x)))]),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final list = context.watch<AppStore>().transactions.where(_match).toList();
    final groups = <DateTime, List<Transaction>>{};
    for (final t in list) {
      groups.putIfAbsent(startOfDay(t.createdAt), () => []).add(t);
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    final sales = list.where((t) => !t.isBuyback).fold<int>(0, (a, t) => a + t.totalAmount);
    final buys = list.where((t) => t.isBuyback).fold<int>(0, (a, t) => a + t.totalAmount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Summary(sales: sales, buys: buys, count: list.length),
        const SizedBox(height: 10),
        _chips(_types, _type, (x) => setState(() => _type = x)),
        _chips(_dates, _date, (x) => setState(() => _date = x)),
        if (list.isEmpty)
          const EmptyNote('Tidak ada transaksi.')
        else
          for (final d in days) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
              child: Row(
                children: [
                  Text(_dayLabel(d), style: hkText(context, size: 15, weight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  Text(fmtDate(d), style: hkText(context, size: 12.5, muted: true)),
                  const Spacer(),
                  Text(
                    '+ ${rp(groups[d]!.where((t) => !t.isBuyback).fold<int>(0, (a, t) => a + t.totalAmount))}',
                    style: hkText(context, size: 13, weight: FontWeight.w700, color: c.ok),
                  ),
                ],
              ),
            ),
            for (final (i, t) in groups[d]!.indexed)
              _TimelineItem(key: ValueKey('$_type-$_date-${t.id}'), t: t, index: i, last: i == groups[d]!.length - 1),
          ],
      ],
    );
  }
}

/// Ringkasan kas: uang masuk dari penjualan lawan uang keluar untuk buyback.
class _Summary extends StatelessWidget {
  const _Summary({required this.sales, required this.buys, required this.count});
  final int sales, buys, count;

  Widget _col(BuildContext context, String label, int v, Color color) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: hkText(context, size: 12.5, muted: true)),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: CountUpText(rp(v), style: hkText(context, size: 22, weight: FontWeight.w800, color: color))),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final total = sales + buys;
    final net = sales - buys;
    return NeuBox(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _col(context, 'Masuk dari penjualan', sales, c.ok),
              const SizedBox(width: 12),
              _col(context, 'Keluar untuk buyback', buys, c.second),
            ],
          ),
          const SizedBox(height: 16),
          NeuBox(
            inset: true,
            radius: 10,
            padding: const EdgeInsets.all(4),
            child: SizedBox(
              height: 10,
              child: total == 0
                  ? const SizedBox.shrink()
                  : Row(
                      children: [
                        if (sales > 0)
                          Expanded(flex: math.max(1, sales * 1000 ~/ total), child: DecoratedBox(decoration: BoxDecoration(color: c.ok, borderRadius: BorderRadius.circular(6)))),
                        if (sales > 0 && buys > 0) const SizedBox(width: 3),
                        if (buys > 0)
                          Expanded(flex: math.max(1, buys * 1000 ~/ total), child: DecoratedBox(decoration: BoxDecoration(color: c.second, borderRadius: BorderRadius.circular(6)))),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text('$count transaksi', style: hkText(context, size: 12.5, muted: true))),
              Text('Selisih kas ${net < 0 ? '−' : ''}${rp(net.abs())}', style: hkText(context, size: 12.5, weight: FontWeight.w600, color: net < 0 ? c.bad : c.text)),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimelineItem extends StatefulWidget {
  const _TimelineItem({super.key, required this.t, required this.index, required this.last});
  final Transaction t;
  final int index;
  final bool last;

  @override
  State<_TimelineItem> createState() => _TimelineItemState();
}

class _TimelineItemState extends State<_TimelineItem> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final t = widget.t;
    final buy = t.isBuyback;
    final accent = buy ? c.second : c.ok;
    final lines = txLines(t);
    final extra = lines.length - 1;

    return AppearIn(
      index: widget.index,
      child: SizedBox(
        width: double.infinity,
        child: Stack(
          children: [
            Positioned(
              left: 11,
              top: 0,
              bottom: widget.last ? null : 0,
              height: widget.last ? 26 : null,
              width: 2,
              child: DecoratedBox(decoration: BoxDecoration(color: c.line)),
            ),
            Positioned(
              left: 4,
              top: 18,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.bg,
                  border: Border.all(color: accent, width: 3.5),
                  boxShadow: [
                    BoxShadow(color: c.dark, offset: const Offset(2, 2), blurRadius: 4),
                    BoxShadow(color: c.light, offset: const Offset(-2, -2), blurRadius: 4),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 34, bottom: 14),
              child: NeuBox(
                radius: 18,
                padding: const EdgeInsets.all(14),
                onTap: () => setState(() => _open = !_open),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(color: accent.withAlpha(36), borderRadius: BorderRadius.circular(13)),
                          child: Icon(buy ? Icons.swap_horiz : Icons.shopping_bag_outlined, color: accent, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(lines.first.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: hkText(context, size: 15, weight: FontWeight.w600)),
                              const SizedBox(height: 3),
                              Text('${_time(t.createdAt)} · ${t.paymentMethod}${extra > 0 ? ' · +$extra barang' : ''}', style: hkText(context, size: 12.5, muted: true)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${buy ? '−' : '+'} ${rp(t.totalAmount)}', style: hkText(context, size: 15, weight: FontWeight.w700, color: accent)),
                            Icon(_open ? Icons.expand_less : Icons.expand_more, size: 18, color: c.muted),
                          ],
                        ),
                      ],
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: _open ? _Details(t: t, lines: lines) : const SizedBox(width: double.infinity),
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

class _Details extends StatelessWidget {
  const _Details({required this.t, required this.lines});
  final Transaction t;
  final List<TxLine> lines;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Dash(),
        for (final l in lines)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.name, style: hkText(context, size: 14, weight: FontWeight.w600)),
                      Text('${l.qty} × ${rp(l.price)}', style: hkText(context, size: 12.5, muted: true)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(rp(l.qty * l.price), style: hkText(context, size: 14, weight: FontWeight.w600)),
              ],
            ),
          ),
        const _Dash(),
        Row(
          children: [
            Expanded(child: Text('Struk #${t.id} · ${fmtDateTime(t.createdAt)}', style: hkText(context, size: 12, muted: true))),
            Text(rp(t.totalAmount), style: hkText(context, size: 16, weight: FontWeight.w800, color: c.primary)),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Tag(t.isBuyback ? 'Buyback' : 'Penjualan', kind: t.isBuyback ? TagKind.second : TagKind.ok),
            Tag(t.paymentMethod),
          ],
        ),
      ],
    );
  }
}

class _Dash extends StatelessWidget {
  const _Dash();

  @override
  Widget build(BuildContext context) {
    final color = context.hk.line;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: LayoutBuilder(
        builder: (_, box) {
          final n = math.max(1, (box.maxWidth / 9).floor());
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (var i = 0; i < n; i++) Container(width: 5, height: 1.5, color: color)],
          );
        },
      ),
    );
  }
}
