import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/installment.dart';
import '../../core/widgets/neu.dart';
import '../../models/device.dart';
// halaman kalkulator
/// Dipakai semua role. Dibuka dari menu (Staf), Detail Produk (harga terisi
/// otomatis), atau pintasan Beranda. Bunga diisi manual oleh masing-masing pengguna.
class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key, this.device});
  final Device? device;

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  late final TextEditingController _price;
  final _dp = TextEditingController();
  final _rate = TextEditingController(text: '2,6');
  int _tenor = 6;

  @override
  void initState() {
    super.initState();
    final d = widget.device;
    _price = TextEditingController(text: d == null ? '' : rp(d.sellPrice));
  }

  @override
  void dispose() {
    _price.dispose();
    _dp.dispose();
    _rate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final rate = double.tryParse(_rate.text.trim().replaceAll(',', '.')) ?? 0;
    final price = digits(_price.text);
    final r = simulate(price: price, dp: digits(_dp.text), tenor: _tenor, ratePct: rate);

    return hkPage(context, narrow: true, [
      PageHeader(title: 'Simulasi cicilan', subtitle: widget.device == null ? 'Input manual' : 'Terisi dari ${widget.device!.modelSeries}'),
      HkTextField(label: 'Harga barang', controller: _price, money: true, hint: 'Rp 0', onChanged: (_) => setState(() {})),
      HkTextField(label: 'Uang muka / DP (opsional)', controller: _dp, money: true, hint: 'Rp 0', onChanged: (_) => setState(() {})),
      Padding(padding: const EdgeInsets.only(top: 20, bottom: 10), child: Text('Tenor', style: hkText(context, size: 13, weight: FontWeight.w500, muted: true))),
      ChipSelect(options: [for (final t in tenors) '$t bulan'], value: '$_tenor bulan', onChanged: (v) => setState(() => _tenor = int.parse(v!.split(' ').first))),
      const SizedBox(height: 12),
      HkTextField(label: 'Bunga per bulan (%)', controller: _rate, decimal: true, hint: '0', onChanged: (_) => setState(() {})),
      const SizedBox(height: 20),
      NeuBox(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Estimasi cicilan per bulan', style: hkText(context, size: 13, muted: true)),
            const SizedBox(height: 6),
            FittedBox(fit: BoxFit.scaleDown, child: Text(rp(r.perMonth), style: hkText(context, size: 34, weight: FontWeight.w700, color: c.primary))),
            const SizedBox(height: 16),
            _line(context, 'Total cicilan $_tenor bulan', rp(r.totalInstallment)),
            _line(context, 'Total bayar (termasuk DP)', rp(r.totalPaid)),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Text(
        'Ini hanya simulasi. Nominal final mengikuti aplikasi Kredivo atau SPayLater masing-masing pembeli.',
        style: hkText(context, size: 12.5, muted: true),
      ),
    ]);
  }

  Widget _line(BuildContext context, String l, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(l, style: hkText(context, size: 14, muted: true)), Text(v, style: hkText(context, size: 15, weight: FontWeight.w600))],
        ),
      );
}
