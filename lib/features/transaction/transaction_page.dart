import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/neu.dart';
import 'buyback_view.dart';
import 'history_panel.dart';
import 'sale_desk.dart';

/// Menu Transaksi (Admin): tab Penjualan, Buyback, dan Riwayat.
class TransactionPage extends StatefulWidget {
  const TransactionPage({super.key});

  @override
  State<TransactionPage> createState() => _TransactionPageState();
}

class _TransactionPageState extends State<TransactionPage> {
  static const _tabs = ['Penjualan', 'Buyback', 'Riwayat'];
  static const _icons = [Icons.point_of_sale, Icons.swap_horiz, Icons.receipt_long_outlined];
  int _tab = 0;
  int _formKey = 0; // naik setelah buyback tersimpan supaya form kosong lagi
  final _cart = SaleCart(); // struk penjualan, bertahan saat pindah tab

  @override
  void dispose() {
    _cart.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final sales = context.watch<AppStore>().transactions.where((t) => !t.isBuyback && sameDay(t.createdAt, now)).toList();
    final sum = sales.fold<int>(0, (a, t) => a + t.totalAmount);
    final header = PageHeader(
      title: 'Transaksi',
      subtitle: sales.isEmpty ? 'Belum ada penjualan hari ini' : '${sales.length} penjualan hari ini · ${rp(sum)}',
    );
    final tabs = _Segmented(labels: _tabs, icons: _icons, index: _tab, onChanged: (i) => setState(() => _tab = i));

    // Tab Penjualan mengatur gulirnya sendiri (kolom struk dan bilah struk
    // yang menempel), tab lain memakai halaman gulir biasa.
    if (_tab == 0) {
      final pad = context.isDesktop ? 32.0 : 20.0;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(pad, pad, pad, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [header, tabs]),
          ),
          Expanded(child: SaleDesk(cart: _cart, inset: pad)),
        ],
      );
    }
    return hkPage(context, narrow: _tab == 1, [
      header,
      tabs,
      const SizedBox(height: 20),
      switch (_tab) {
        1 => BuybackView(key: ValueKey(_formKey), onDone: () => setState(() => _formKey++)),
        _ => const HistoryPanel(),
      },
    ]);
  }
}

/// Pemilih tab berbentuk lintasan cekung dengan penanda timbul yang bergeser.
class _Segmented extends StatelessWidget {
  const _Segmented({required this.labels, required this.icons, required this.index, required this.onChanged});
  final List<String> labels;
  final List<IconData> icons;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final n = labels.length;
    return NeuBox(
      inset: true,
      radius: 18,
      padding: const EdgeInsets.all(5),
      child: SizedBox(
        height: 46,
        child: Stack(
          children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment(-1 + 2 * index / (n - 1), 0),
              child: FractionallySizedBox(
                widthFactor: 1 / n,
                heightFactor: 1,
                child: const NeuBox(radius: 13, padding: EdgeInsets.zero, child: SizedBox.expand()),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < n; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == index,
                      label: labels[i],
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(i),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(icons[i], size: 18, color: i == index ? c.primary : c.muted),
                                const SizedBox(width: 6),
                                Text(labels[i], style: hkText(context, size: 13.5, weight: FontWeight.w600, color: i == index ? c.primary : c.muted)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Dokumentasi: Halaman utama transaksi penjualan dan buyback
