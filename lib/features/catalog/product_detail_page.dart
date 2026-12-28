import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/neu.dart';
import '../calculator/calculator_page.dart';
import '../transaction/sale_panel.dart';
import 'condition_form_page.dart';
import 'device_form.dart';

class ProductDetailPage extends StatelessWidget {
  const ProductDetailPage(this.id, {super.key});
  final int id;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final d = s.deviceById(id);
    if (d == null) {
      // Unit sudah dihapus (mis. lewat Edit), kembali ke daftar.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).maybePop();
      });
      return const Scaffold();
    }
    final c = context.hk;
    final role = s.role;
    if (role == null) return const Scaffold();
    final rows = [
      ('Kategori', d.category),
      ('Merk', d.brand),
      ('Penyimpanan', d.storage),
      ('Jaringan', d.networkLabel),
      ('Status IMEI', d.imeiStatus),
      ('Kelengkapan', d.completeness),
      ('Masuk stok', fmtDate(d.createdAt)),
      if (role != Role.staf) ('Harga modal', rp(d.buyPrice)),
    ];

    return hkPage(context, narrow: true, [
      const PageHeader(title: 'Detail produk'),
      NeuBox(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Tag(d.isAvailable ? 'Ready stock: ${d.stock} unit' : 'Stok habis', kind: d.isAvailable ? TagKind.ok : TagKind.bad),
                Tag(d.condition == 'Baru' ? 'Baru' : 'Second / Like New', kind: d.condition == 'Baru' ? TagKind.ok : TagKind.second),
              ],
            ),
            const SizedBox(height: 16),
            Text(d.modelSeries, style: hkText(context, size: 24, weight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(rp(d.sellPrice), style: hkText(context, size: 26, weight: FontWeight.w700, color: c.primary)),
          ],
        ),
      ),
      if (d.hasDefect) ...[const SizedBox(height: 16), WarnBox('Informasikan ke pembeli sebelum transaksi: ${d.defectNotes}.', severe: d.severeDefect)],
      const SizedBox(height: 16),
      NeuBox(
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(rows[i].$1, style: hkText(context, size: 13.5, muted: true)),
                    const SizedBox(width: 16),
                    Flexible(child: Text(rows[i].$2, textAlign: TextAlign.right, style: hkText(context, size: 14.5, weight: FontWeight.w600))),
                  ],
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Row(
        children: [
          Expanded(child: SoftButton('Simulasi', icon: Icons.calculate_outlined, onPressed: () => pushPage(context, CalculatorPage(device: d)))),
          if (role != Role.owner) ...[
            const SizedBox(width: 12),
            Expanded(child: SoftButton('Update kondisi', icon: Icons.edit_outlined, onPressed: () => pushPage(context, ConditionFormPage(d.id)))),
          ],
        ],
      ),
      if (role == Role.admin) ...[
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: SoftButton('Edit stok', icon: Icons.inventory_2_outlined, onPressed: () => pushPage(context, DeviceFormPage(device: d)))),
            const SizedBox(width: 12),
            Expanded(
              child: PrimaryButton('Checkout', icon: Icons.shopping_cart_outlined, onPressed: () {
                if (!d.isAvailable) {
                  toast(context, 'Stok habis, tidak bisa checkout');
                  return;
                }
                pushPage(context, CheckoutPage(initialKey: 'd${d.id}'));
              }),
            ),
          ],
        ),
      ],
    ]);
  }
}
