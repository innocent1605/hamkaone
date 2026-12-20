import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/neu.dart';
import '../../models/accessory.dart';
import '../../models/device.dart';

/// Label stok singkat supaya muat satu baris di kartu.
Tag _stockTag(int stock) => Tag(
      stock == 0
          ? 'Habis'
          : stock <= 2
              ? 'Sisa $stock'
              : 'Stok $stock',
      kind: stock == 0
          ? TagKind.bad
          : stock <= 2
              ? TagKind.warn
              : TagKind.ok,
    );

/// Deretan tag satu baris. Kalau kartu sempit, tag mengecil, tidak turun baris,
/// sehingga tinggi semua kartu sama.
class _OneLine extends StatelessWidget {
  const _OneLine(this.children);
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                children[i],
              ],
            ],
          ),
        ),
      );
}

/// Ringkasan minus satu baris: minus pertama, ditambah "+N" bila lebih dari satu.
class _MinusChip extends StatelessWidget {
  const _MinusChip(this.items, {required this.severe});
  final List<String> items;
  final bool severe;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final fg = severe ? c.bad : c.warn;
    final bg = severe ? c.badBg : c.warnBg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: fg, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              items.first,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
          if (items.length > 1) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(color: fg, borderRadius: BorderRadius.circular(8)),
              child: Text('+${items.length - 1}', style: TextStyle(color: bg, fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ],
        ],
      ),
    );
  }
}

Widget _titleRow(BuildContext context, String title, int price) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: hkText(context, size: 16, weight: FontWeight.w600)),
        ),
        const SizedBox(width: 10),
        Text(rp(price), style: hkText(context, size: 16, weight: FontWeight.w700)),
      ],
    );

class DeviceCard extends StatelessWidget {
  const DeviceCard(this.d, {super.key, this.onTap});
  final Device d;
  final VoidCallback? onTap;

  /// Tinggi baris stok + minus dicadangkan tetap, walau unit tidak punya minus.
  static const double _bottomHeight = 40;

  @override
  Widget build(BuildContext context) {
    final minus = d.defects;
    return NeuBox(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titleRow(context, d.modelSeries, d.sellPrice),
          const SizedBox(height: 10),
          _OneLine([
            Tag(d.storage),
            Tag(d.networkLabel),
            Tag(d.completeness),
            Tag(d.condition == 'Baru' ? 'Baru' : 'Second', kind: d.condition == 'Baru' ? TagKind.ok : TagKind.second),
          ]),
          const SizedBox(height: 10),
          SizedBox(
            height: _bottomHeight,
            child: Row(
              children: [
                _stockTag(d.stock),
                if (minus.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Expanded(child: _MinusChip(minus, severe: d.severeDefect)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AccessoryCard extends StatelessWidget {
  const AccessoryCard(this.a, {super.key, this.onTap});
  final Accessory a;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => NeuBox(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _titleRow(context, a.name, a.sellPrice),
            const SizedBox(height: 10),
            _OneLine([
              Tag(a.type),
              Tag(a.brand),
              if (a.compatibility != null && a.compatibility!.isNotEmpty) Tag(a.compatibility!),
              _stockTag(a.stock),
            ]),
          ],
        ),
      );
}
