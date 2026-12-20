import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/anim.dart';
import '../../core/widgets/neu.dart';
import '../catalog/product_card.dart';

/// Halaman checkout yang dibuka dari Detail Produk (item sudah terpilih).
class CheckoutPage extends StatelessWidget {
  const CheckoutPage({super.key, this.initialKey});
  final String? initialKey;

  @override
  Widget build(BuildContext context) => hkPage(context, narrow: true, [
        const PageHeader(title: 'Checkout'),
        SalePanel(
            initialKey: initialKey, onDone: () => Navigator.of(context).pop()),
      ]);
}

/// Panel penjualan: pilih item, jumlah, dan metode bayar. Stok dikurangi lewat
/// `AppStore.sell`, yang menolak jika stok tidak cukup.
class SalePanel extends StatefulWidget {
  const SalePanel({super.key, this.initialKey, this.onDone});
  final String? initialKey;
  final VoidCallback? onDone;

  @override
  State<SalePanel> createState() => _SalePanelState();
}

class _SalePanelState extends State<SalePanel> {
  String? _key;
  int _qty = 1;
  late String _pay;

  @override
  void initState() {
    super.initState();
    _key = widget.initialKey;
    _pay = context.read<AppStore>().lastPaymentMethod;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final items = context.watch<AppStore>().sellable;
    if (items.isEmpty) return const EmptyNote('Tidak ada stok untuk dijual.');
    final it =
        items.firstWhere((i) => i.key == _key, orElse: () => items.first);
    final qty = _qty.clamp(1, it.stock).toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Item',
                style: hkText(context,
                    size: 13, weight: FontWeight.w500, muted: true))),
        NeuBox(
          inset: true,
          radius: 12,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              dropdownColor: c.bg,
              value: it.key,
              items: [
                for (final i in items)
                  DropdownMenuItem(
                      value: i.key,
                      child: Text(i.name, overflow: TextOverflow.ellipsis))
              ],
              onChanged: (v) => setState(() {
                _key = v;
                _qty = 1;
              }),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (it.device != null)
          DeviceCard(it.device!)
        else
          AccessoryCard(it.accessory!),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
                child: Text('Jumlah (maks ${it.stock})',
                    style: hkText(context,
                        size: 13, weight: FontWeight.w500, muted: true))),
            NeuIconButton(
                icon: Icons.remove,
                label: 'Kurangi jumlah',
                onTap: () => setState(() => _qty = qty > 1 ? qty - 1 : 1)),
            SizedBox(
                width: 48,
                child: Center(
                    child: AnimatedNumberSwap('$qty',
                        style: hkText(context,
                            size: 18, weight: FontWeight.w700)))),
            NeuIconButton(
                icon: Icons.add,
                label: 'Tambah jumlah',
                onTap: () =>
                    setState(() => _qty = qty < it.stock ? qty + 1 : qty)),
          ],
        ),
        const SizedBox(height: 20),
        Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('Metode pembayaran',
                style: hkText(context,
                    size: 13, weight: FontWeight.w500, muted: true))),
        for (final (name, desc) in paymentMethods)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: NeuBox(
              selected: _pay == name,
              onTap: () => setState(() => _pay = name),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: hkText(context,
                                size: 15, weight: FontWeight.w700)),
                        Text(desc,
                            style: hkText(context, size: 12.5, muted: true))
                      ],
                    ),
                  ),
                  Icon(
                      _pay == name
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: _pay == name ? c.primary : c.muted),
                ],
              ),
            ),
          ),
        if (_pay != 'Cash')
          WarnBox(
              'Pastikan pembayaran di aplikasi $_pay sudah berhasil sebelum konfirmasi.'),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Total', style: hkText(context, size: 14, muted: true)),
            Text(rp(qty * it.price),
                style: hkText(context, size: 26, weight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 16),
        PrimaryButton('Konfirmasi pembayaran',
            onPressed: () => _confirmAndPay(it, qty)),
      ],
    );
  }

  /// Pengaman agar tidak sengaja kepencet: pembayaran hanya dijalankan
  /// setelah pengguna menekan "Bayar" pada ringkasan transaksi.
  Future<void> _confirmAndPay(SellItem it, int qty) async {
    HapticFeedback.lightImpact();
    final store = context.read<AppStore>();
    final pay = _pay;
    final total = qty * it.price;
    var confirmed = false;
    await showAdaptiveSheet(
      context,
      (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Konfirmasi pembayaran',
              style: hkText(ctx, size: 18, weight: FontWeight.w700)),
          const SizedBox(height: 16),
          for (final (label, value) in [
            ('Item', it.name),
            ('Jumlah', '$qty'),
            ('Harga satuan', rp(it.price)),
            ('Metode pembayaran', pay),
            ('Stok tersisa', '${it.stock - qty}'),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(label, style: hkText(ctx, muted: true)),
                  const SizedBox(width: 16),
                  Flexible(
                      child: Text(value,
                          textAlign: TextAlign.right,
                          style: hkText(ctx, weight: FontWeight.w600))),
                ],
              ),
            ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total', style: hkText(ctx, muted: true)),
              Text(rp(total),
                  style: hkText(ctx,
                      size: 20,
                      weight: FontWeight.w700,
                      color: ctx.hk.primary)),
            ],
          ),
          if (pay != 'Cash') ...[
            const SizedBox(height: 14),
            WarnBox(
                'Pastikan pembayaran di aplikasi $pay sudah berhasil sebelum menekan Bayar.'),
          ],
          const SizedBox(height: 20),
          PrimaryButton('Bayar ${rp(total)}', onPressed: () {
            confirmed = true;
            Navigator.pop(ctx);
          }),
          const SizedBox(height: 10),
          SoftButton('Batal', onPressed: () => Navigator.pop(ctx)),
        ],
      ),
    );
    if (!confirmed || !mounted) return;
    final err = store.sell(it.key, qty, pay);
    if (err != null) {
      toast(context, err);
      return;
    }
    HapticFeedback.mediumImpact();
    await _showSuccess(
        total: total, subtitle: 'Lunas via $pay • ${it.name} ×$qty');
    if (!mounted) return;
    setState(() => _qty = 1);
    widget.onDone?.call();
  }

  Future<void> _showSuccess({required int total, required String subtitle}) {
    final c = context.hk;
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: c.bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: _SuccessPayment(total: total, subtitle: subtitle),
          ),
        ),
      ),
    );
  }
}

/// Layar sukses pembayaran: ceklis tergambar bertahap, nominal lunas,
/// lalu tombol Selesai yang menutup dialog.
class _SuccessPayment extends StatefulWidget {
  const _SuccessPayment({required this.total, required this.subtitle});
  final int total;
  final String subtitle;

  @override
  State<_SuccessPayment> createState() => _SuccessPaymentState();
}

class _SuccessPaymentState extends State<_SuccessPayment>
    with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 700))
    ..forward();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Semantics(
            label: 'Pembayaran berhasil',
            child: SizedBox(
              width: 96,
              height: 96,
              child: AnimatedBuilder(
                animation: _anim,
                builder: (_, __) => CustomPaint(
                    painter: _CheckPainter(
                        MediaQuery.disableAnimationsOf(context)
                            ? 1.0
                            : _anim.value,
                        c.ok)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('Pembayaran berhasil',
            textAlign: TextAlign.center,
            style: hkText(context, size: 20, weight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text(rp(widget.total),
            textAlign: TextAlign.center,
            style: hkText(context,
                size: 26, weight: FontWeight.w700, color: c.primary)),
        const SizedBox(height: 6),
        Text(widget.subtitle,
            textAlign: TextAlign.center,
            style: hkText(context, size: 13, muted: true)),
        const SizedBox(height: 24),
        PrimaryButton('Selesai', onPressed: () => Navigator.pop(context)),
      ],
    );
  }
}

/// Lingkaran hijau yang tumbuh lalu ceklis putih yang tergambar bertahap.
class _CheckPainter extends CustomPainter {
  _CheckPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide / 2;
    final grow = (t / 0.5).clamp(0.0, 1.0);
    final radius = r * (1 - (1 - grow) * (1 - grow) * (1 - grow));
    if (radius <= 0) return;
    canvas.drawCircle(center, radius, Paint()..color = color);
    final checkT = ((t - 0.35) / 0.65).clamp(0.0, 1.0);
    if (checkT <= 0) return;
    final p1 = center + Offset(-r * .38, r * .02);
    final p2 = center + Offset(-r * .12, r * .28);
    final p3 = center + Offset(r * .42, -r * .30);
    final seg1 = (checkT / .4).clamp(0.0, 1.0);
    final end1 = Offset.lerp(p1, p2, seg1)!;
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .16
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawLine(p1, end1, paint);
    if (seg1 >= 1) {
      final seg2 = ((checkT - .4) / .6).clamp(0.0, 1.0);
      canvas.drawLine(p2, Offset.lerp(p2, p3, seg2)!, paint);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.t != t || old.color != color;
}
