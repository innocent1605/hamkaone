import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/neu.dart';

/// Isi struk yang sedang dibuat. Dipegang oleh TransactionPage supaya tidak
/// hilang saat pindah tab Penjualan / Buyback / Riwayat.
class SaleCart extends ChangeNotifier {
  /// Kunci barang (d<id> atau a<id>) ke jumlahnya, urut sesuai ditambahkan.
  final Map<String, int> lines = {};
  String? pay;

  void add(String key) {
    lines[key] = (lines[key] ?? 0) + 1;
    notifyListeners();
  }

  void setQty(String key, int qty) {
    if (qty < 1) return;
    lines[key] = qty;
    notifyListeners();
  }

  void remove(String key) {
    lines.remove(key);
    notifyListeners();
  }

  void clear() {
    lines.clear();
    notifyListeners();
  }

  void setPay(String p) {
    pay = p;
    notifyListeners();
  }
}

typedef _Line = (SellItem, int);

/// Meja kasir untuk tab Penjualan (Admin).
///
/// Satu pembeli bisa membeli beberapa barang sekaligus: ketuk barang untuk
/// menambahkannya ke struk, atur jumlahnya, pilih cara bayar, lalu bayar
/// sekali untuk semuanya. Layar lebar memakai dua kolom yang bisa digulir
/// sendiri-sendiri (struk tetap terlihat saat daftar digulir). Layar sempit
/// memakai daftar barang dengan bilah struk yang menempel di bawah; ketuk
/// bilah itu untuk membuka struk lengkap.
class SaleDesk extends StatefulWidget {
  const SaleDesk({super.key, required this.cart, this.inset = 20});
  final SaleCart cart;

  /// Jarak kiri-kanan. Dipegang di sini (bukan di luar) supaya bayangan kartu
  /// tidak terpotong oleh area gulir.
  final double inset;

  @override
  State<SaleDesk> createState() => _SaleDeskState();
}

class _SaleDeskState extends State<SaleDesk> {
  static const _cap = 6;
  static const _kinds = ['Semua', 'Device', 'Aksesoris'];

  final _search = TextEditingController();
  int _kind = 0;
  bool _showAll = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // ---------- Data ----------

  List<_Line> _resolve(List<SellItem> items) {
    final out = <_Line>[];
    for (final e in widget.cart.lines.entries) {
      SellItem? found;
      for (final i in items) {
        if (i.key == e.key) found = i;
      }
      if (found != null) out.add((found, e.value.clamp(1, found.stock).toInt()));
    }
    return out;
  }

  int _total(List<_Line> lines) => lines.fold<int>(0, (a, l) => a + l.$1.price * l.$2);
  int _pieces(List<_Line> lines) => lines.fold<int>(0, (a, l) => a + l.$2);

  String _haystack(SellItem i) {
    final d = i.device;
    if (d != null) return '${d.brand} ${d.modelSeries} ${d.storage} ${d.category}';
    final a = i.accessory!;
    return '${a.name} ${a.brand} ${a.type}';
  }

  List<SellItem> _filter(List<SellItem> all) {
    final q = _search.text.trim().toLowerCase();
    return all.where((i) {
      if (_kind == 1 && i.device == null) return false;
      if (_kind == 2 && i.accessory == null) return false;
      return q.isEmpty || _haystack(i).toLowerCase().contains(q);
    }).toList();
  }

  void _add(SellItem i, int inCart) {
    FocusScope.of(context).unfocus();
    if (inCart >= i.stock) {
      toast(context, 'Stok ${i.name} hanya ${i.stock}');
      return;
    }
    HapticFeedback.selectionClick();
    widget.cart.add(i.key);
  }

  // ---------- Build ----------

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: widget.cart, builder: (context, _) => _content(context));

  Widget _content(BuildContext context) {
    final store = context.watch<AppStore>();
    final items = store.sellable;
    final lines = _resolve(items);
    if (items.isEmpty && lines.isEmpty) return const EmptyNote('Tidak ada stok untuk dijual.');
    final total = _total(lines);
    final pay = widget.cart.pay ?? store.lastPaymentMethod;
    final picker = _picker(context, _filter(items), lines);

    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 760) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 5, child: SingleChildScrollView(padding: EdgeInsets.fromLTRB(widget.inset, 8, 12, 24), child: picker)),
              Expanded(
                flex: 4,
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(12, 8, widget.inset, 24),
                  child: lines.isEmpty ? const _EmptyTicket() : _ticket(context, lines, total, pay),
                ),
              ),
            ],
          );
        }
        return Stack(
          children: [
            ListView(padding: EdgeInsets.fromLTRB(widget.inset, 8, widget.inset, lines.isEmpty ? 24 : 110), children: [picker]),
            if (lines.isNotEmpty)
              Positioned(
                left: widget.inset,
                right: widget.inset,
                bottom: 14,
                child: _CartBar(pieces: _pieces(lines), total: total, onTap: () => _openSheet(context)),
              ),
          ],
        );
      },
    );
  }

  // ---------- Daftar barang ----------

  Widget _picker(BuildContext context, List<SellItem> results, List<_Line> lines) {
    final c = context.hk;
    final inCart = {for (final l in lines) l.$1.key: l.$2};
    final shown = _showAll ? results : results.take(_cap).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NeuBox(
          inset: true,
          radius: 14,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() => _showAll = false),
            style: hkText(context, size: 15),
            decoration: InputDecoration(
              border: InputBorder.none,
              icon: Icon(Icons.search, color: c.muted),
              hintText: 'Cari unit atau aksesoris',
              hintStyle: TextStyle(color: c.muted),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      icon: Icon(Icons.close, color: c.muted, size: 20),
                      onPressed: () => setState(() {
                        _search.clear();
                        _showAll = false;
                      }),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final (i, label) in _kinds.indexed)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == _kinds.length - 1 ? 0 : 10),
                  child: HkChip(label, selected: _kind == i, onTap: () => setState(() {
                        _kind = i;
                        _showAll = false;
                      })),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 12),
          child: Text('${results.length} item siap dijual · ketuk untuk menambah ke struk', style: hkText(context, size: 13, muted: true)),
        ),
        if (results.isEmpty)
          const EmptyNote('Tidak ada yang cocok. Coba kata lain.')
        else
          for (final i in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ItemRow(i, inCart: inCart[i.key] ?? 0, onTap: () => _add(i, inCart[i.key] ?? 0)),
            ),
        if (!_showAll && results.length > _cap)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: SoftButton('Tampilkan ${results.length - _cap} lainnya', icon: Icons.expand_more, onPressed: () => setState(() => _showAll = true)),
          ),
      ],
    );
  }

  // ---------- Struk ----------

  Widget _ticket(BuildContext context, List<_Line> lines, int total, String pay) {
    final c = context.hk;
    final desc = paymentMethods.firstWhere((p) => p.$1 == pay, orElse: () => paymentMethods.first).$2;
    final cart = widget.cart;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: ShapeDecoration(
            color: c.light,
            shape: const _ReceiptShape(),
            shadows: [
              BoxShadow(color: c.dark, offset: const Offset(6, 6), blurRadius: 14),
              BoxShadow(color: c.light, offset: const Offset(-6, -6), blurRadius: 14),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('STRUK PENJUALAN', style: hkText(context, size: 11, weight: FontWeight.w700, muted: true).copyWith(letterSpacing: 1.4))),
                    TextButton(
                      onPressed: () async {
                        final ok = await confirmDialog(context, 'Kosongkan struk?', 'Semua barang di struk akan dihapus.', 'Kosongkan', danger: true);
                        if (ok) cart.clear();
                      },
                      style: TextButton.styleFrom(foregroundColor: c.bad, visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 30)),
                      child: const Text('Kosongkan', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                Text('$storeName · ${fmtDate(DateTime.now())}', style: hkText(context, size: 12, muted: true)),
                const _Dashed(),
                for (final (i, l) in lines.indexed) ...[
                  if (i > 0) Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Divider(height: 1, color: c.line)),
                  _LineTile(
                    item: l.$1,
                    qty: l.$2,
                    onQty: (v) => cart.setQty(l.$1.key, v.clamp(1, l.$1.stock).toInt()),
                    onRemove: () => cart.remove(l.$1.key),
                  ),
                ],
                const _Dashed(),
                Text('DIBAYAR VIA', style: hkText(context, size: 11, weight: FontWeight.w700, muted: true).copyWith(letterSpacing: 1.4)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final (i, m) in paymentMethods.indexed)
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: i == paymentMethods.length - 1 ? 0 : 8),
                          child: _PayTile(name: m.$1, selected: pay == m.$1, onTap: () => cart.setPay(m.$1)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(desc, style: hkText(context, size: 12.5, muted: true)),
                if (pay != 'Cash') ...[
                  const SizedBox(height: 12),
                  WarnBox('Pastikan pembayaran di aplikasi $pay sudah berhasil sebelum menekan Bayar.'),
                ],
                const _Dashed(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('TOTAL', style: hkText(context, size: 12, weight: FontWeight.w700, muted: true).copyWith(letterSpacing: 1.4)),
                          Text('${_pieces(lines)} barang', style: hkText(context, size: 12, muted: true)),
                        ],
                      ),
                    ),
                    _AnimatedRp(total, style: hkText(context, size: 28, weight: FontWeight.w800, color: c.primary)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        PrimaryButton('Bayar ${rp(total)}', icon: Icons.check_circle_outline, onPressed: () => _checkout(lines, total, pay)),
      ],
    );
  }

  void _openSheet(BuildContext context) {
    final c = context.hk;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: c.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sheet) => ListenableBuilder(
        listenable: widget.cart,
        builder: (sheet, _) {
          final store = sheet.watch<AppStore>();
          final lines = _resolve(store.sellable);
          if (lines.isEmpty) {
            // Struk kosong (dikosongkan atau sudah dibayar): tutup sheet.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (sheet.mounted) Navigator.of(sheet).pop();
            });
            return const SizedBox(height: 120);
          }
          final pay = widget.cart.pay ?? store.lastPaymentMethod;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: sheet.hk.line, borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 18),
                _ticket(sheet, lines, _total(lines), pay),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _checkout(List<_Line> lines, int total, String pay) async {
    HapticFeedback.lightImpact();
    final store = context.read<AppStore>();
    final names = [for (final l in lines) l.$2 > 1 ? '${l.$1.name} ×${l.$2}' : l.$1.name];
    final listText = names.map((n) => '• $n').join('\n');
    final note = pay == 'Cash' ? '' : '\n\nPastikan pembayaran di aplikasi $pay sudah berhasil.';
    final ok = await confirmDialog(context, 'Bayar ${rp(total)}?', '$listText\n\nVia $pay.$note', 'Bayar');
    if (!ok || !mounted) return;
    final err = store.sellCart([for (final l in lines) (l.$1.key, l.$2)], pay);
    if (err != null) {
      toast(context, err);
      return;
    }
    HapticFeedback.mediumImpact();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PaidDialog(total: total, lines: names, pay: pay),
    );
    if (!mounted) return;
    widget.cart.clear();
  }
}

// ---------- Bagian-bagian kecil ----------

IconData _iconFor(SellItem i) {
  final a = i.accessory;
  if (a == null) return Icons.smartphone;
  return switch (a.type) {
    'Charger' => Icons.bolt,
    'Kabel Data' => Icons.cable,
    'Casing' => Icons.phone_android,
    'Tempered Glass' => Icons.crop_portrait,
    'TWS' => Icons.headphones,
    _ => Icons.widgets_outlined,
  };
}

String _subtitle(SellItem item) {
  final d = item.device;
  if (d != null) return '${d.storage} · ${d.networkLabel} · ${d.condition}';
  final a = item.accessory!;
  return '${a.brand} · ${a.type}';
}

class _ItemRow extends StatelessWidget {
  const _ItemRow(this.item, {required this.inCart, required this.onTap});
  final SellItem item;
  final int inCart;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final d = item.device;
    final low = item.stock <= 2;
    return NeuBox(
      radius: 16,
      selected: inCart > 0,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          NeuBox(radius: 12, padding: EdgeInsets.zero, child: SizedBox(width: 40, height: 40, child: Icon(_iconFor(item), color: c.primary, size: 20))),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: hkText(context, size: 14.5, weight: FontWeight.w600))),
                    if (d != null && d.hasDefect) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.warning_amber_rounded, size: 16, color: d.severeDefect ? c.bad : c.warn),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(_subtitle(item), maxLines: 1, overflow: TextOverflow.ellipsis, style: hkText(context, size: 12.5, muted: true)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(rp(item.price), style: hkText(context, size: 14, weight: FontWeight.w700)),
              const SizedBox(height: 3),
              if (inCart > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: c.primary.withAlpha(35), borderRadius: BorderRadius.circular(8)),
                  child: Text('di struk ×$inCart', style: TextStyle(color: c.primary, fontSize: 11.5, fontWeight: FontWeight.w700)),
                )
              else
                Text(low ? 'Sisa ${item.stock}' : 'Stok ${item.stock}', style: hkText(context, size: 12, weight: low ? FontWeight.w600 : FontWeight.w400, color: low ? c.warn : c.muted)),
            ],
          ),
        ],
      ),
    );
  }
}

class _LineTile extends StatelessWidget {
  const _LineTile({required this.item, required this.qty, required this.onQty, required this.onRemove});
  final SellItem item;
  final int qty;
  final ValueChanged<int> onQty;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final d = item.device;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, style: hkText(context, size: 15, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(_subtitle(item), style: hkText(context, size: 12.5, muted: true)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(rp(item.price * qty), style: hkText(context, size: 15, weight: FontWeight.w700)),
          ],
        ),
        if (d != null && d.hasDefect)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, size: 15, color: d.severeDefect ? c.bad : c.warn),
                const SizedBox(width: 6),
                Expanded(child: Text('Minus: ${d.defectNotes}. Informasikan ke pembeli.', style: TextStyle(color: d.severeDefect ? c.bad : c.warn, fontSize: 12.5, fontWeight: FontWeight.w600))),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            _MiniStepper(qty: qty, max: item.stock, onChanged: onQty),
            const SizedBox(width: 10),
            Expanded(child: Text('× ${rp(item.price)}', style: hkText(context, size: 12.5, muted: true))),
            IconButton(
              tooltip: 'Hapus dari struk',
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.delete_outline, color: c.muted, size: 20),
              onPressed: onRemove,
            ),
          ],
        ),
      ],
    );
  }
}

class _MiniStepper extends StatelessWidget {
  const _MiniStepper({required this.qty, required this.max, required this.onChanged});
  final int qty, max;
  final ValueChanged<int> onChanged;

  Widget _btn(BuildContext context, IconData icon, String label, VoidCallback onTap) => Semantics(
        button: true,
        label: label,
        child: NeuBox(radius: 12, padding: EdgeInsets.zero, onTap: onTap, child: SizedBox(width: 36, height: 36, child: Icon(icon, size: 18, color: context.hk.text))),
      );

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(context, Icons.remove, 'Kurangi jumlah', () => onChanged(qty > 1 ? qty - 1 : 1)),
          SizedBox(
            width: 38,
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: FadeTransition(opacity: anim, child: child)),
                child: Text('$qty', key: ValueKey<int>(qty), style: hkText(context, size: 16, weight: FontWeight.w700)),
              ),
            ),
          ),
          _btn(context, Icons.add, 'Tambah jumlah', () => onChanged(qty < max ? qty + 1 : qty)),
        ],
      );
}

class _CartBar extends StatelessWidget {
  const _CartBar({required this.pieces, required this.total, required this.onTap});
  final int pieces, total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final onPrimary = Theme.of(context).brightness == Brightness.dark ? const Color(0xFF0B1220) : Colors.white;
    return NeuBox(
      radius: 22,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(15)),
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                child: Text('$pieces', key: ValueKey<int>(pieces), style: TextStyle(color: onPrimary, fontSize: 19, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Struk · $pieces barang', style: hkText(context, size: 12.5, muted: true)),
                _AnimatedRp(total, style: hkText(context, size: 18, weight: FontWeight.w800)),
              ],
            ),
          ),
          Text('Lihat struk', style: hkText(context, size: 13.5, weight: FontWeight.w700, color: c.primary)),
          Icon(Icons.keyboard_arrow_up, color: c.primary),
        ],
      ),
    );
  }
}

class _EmptyTicket extends StatelessWidget {
  const _EmptyTicket();

  @override
  Widget build(BuildContext context) => NeuBox(
        inset: true,
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined, size: 40, color: context.hk.muted),
            const SizedBox(height: 12),
            Text('Struk masih kosong', style: hkText(context, size: 15, weight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Ketuk barang di sebelah kiri untuk menambahkannya. Satu pembeli boleh beli beberapa barang.', textAlign: TextAlign.center, style: hkText(context, size: 13, muted: true)),
          ],
        ),
      );
}

class _PayTile extends StatelessWidget {
  const _PayTile({required this.name, required this.selected, required this.onTap});
  final String name;
  final bool selected;
  final VoidCallback onTap;

  IconData get _icon => switch (name) {
        'Cash' => Icons.payments_outlined,
        'Kredivo' => Icons.credit_card_outlined,
        _ => Icons.shopping_bag_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final color = selected ? c.primary : c.muted;
    return NeuBox(
      radius: 14,
      selected: selected,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: 22, color: color),
          const SizedBox(height: 6),
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: hkText(context, size: 12.5, weight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

/// Garis putus-putus pemisah bagian struk.
class _Dashed extends StatelessWidget {
  const _Dashed();

  @override
  Widget build(BuildContext context) {
    final color = context.hk.line;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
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

/// Nominal rupiah yang bergeser halus saat nilainya berubah.
class _AnimatedRp extends StatelessWidget {
  const _AnimatedRp(this.value, {required this.style});
  final int value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween<double>(end: value.toDouble()),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => Text(rp(v.round()), style: style),
      );
}

/// Bentuk kertas struk: sudut atas membulat, tepi bawah bergerigi.
class _ReceiptShape extends ShapeBorder {
  const _ReceiptShape();

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    const r = 18.0, tooth = 12.0, depth = 7.0;
    final bottom = rect.bottom - depth;
    final path = Path()
      ..moveTo(rect.left, rect.top + r)
      ..quadraticBezierTo(rect.left, rect.top, rect.left + r, rect.top)
      ..lineTo(rect.right - r, rect.top)
      ..quadraticBezierTo(rect.right, rect.top, rect.right, rect.top + r)
      ..lineTo(rect.right, bottom);
    final n = math.max(1, (rect.width / tooth).round());
    final w = rect.width / n;
    for (var i = 0; i < n; i++) {
      final x = rect.right - i * w;
      path.lineTo(x - w / 2, rect.bottom);
      path.lineTo(x - w, bottom);
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;
}

/// Layar setelah bayar: cap LUNAS jatuh ke struk.
class _PaidDialog extends StatefulWidget {
  const _PaidDialog({required this.total, required this.lines, required this.pay});
  final int total;
  final List<String> lines;
  final String pay;

  @override
  State<_PaidDialog> createState() => _PaidDialogState();
}

class _PaidDialogState extends State<_PaidDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final still = MediaQuery.disableAnimationsOf(context);
    final extra = widget.lines.length - 4;
    return Dialog(
      backgroundColor: c.bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 96,
                child: Center(
                  child: AnimatedBuilder(
                    animation: _a,
                    builder: (_, __) {
                      final v = still ? 1.0 : _a.value;
                      final drop = Curves.easeOutCubic.transform((v / 0.55).clamp(0.0, 1.0).toDouble());
                      final scale = 2.6 - 1.6 * drop;
                      final opacity = (v / 0.3).clamp(0.0, 1.0).toDouble();
                      return Opacity(
                        opacity: opacity,
                        child: Transform.rotate(
                          angle: -0.14,
                          child: Transform.scale(
                            scale: scale,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                              decoration: BoxDecoration(border: Border.all(color: c.ok, width: 4), borderRadius: BorderRadius.circular(12)),
                              child: Text('LUNAS', style: TextStyle(color: c.ok, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 4)),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(rp(widget.total), textAlign: TextAlign.center, style: hkText(context, size: 28, weight: FontWeight.w700, color: c.primary)),
              const SizedBox(height: 8),
              for (final n in widget.lines.take(4)) Text(n, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: hkText(context, size: 13, muted: true)),
              if (extra > 0) Text('+$extra barang lainnya', textAlign: TextAlign.center, style: hkText(context, size: 13, muted: true)),
              const SizedBox(height: 4),
              Text('Lunas via ${widget.pay}', textAlign: TextAlign.center, style: hkText(context, size: 13, weight: FontWeight.w600)),
              const SizedBox(height: 24),
              PrimaryButton('Selesai', onPressed: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }
}
