import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/anim.dart';
import '../../core/widgets/neu.dart';
import '../calculator/calculator_page.dart';
import '../catalog/catalog_filter.dart';
import '../catalog/product_card.dart';
import '../catalog/product_detail_page.dart';
import '../settings/staff_page.dart';
import '../shell/shell_controller.dart';
import '../transaction/transaction_card.dart';
import 'home_charts.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final role = s.role;
    if (role == null) return const SizedBox.shrink();
    final desktop = context.isDesktop;
    final money = role != Role.staf;
    final now = DateTime.now();
    final today = s.logs.where((l) => sameDay(l.createdAt, now)).toList();
    final out = today.where((l) => l.direction == 'OUT');
    final inn = today.where((l) => l.direction == 'IN');
    final defects = s.defectDevices;

    void openMinus() {
      final f = context.read<CatalogFilter>();
      f.update(() {
        f.deviceTab = true;
        f.minusOnly = true;
      });
      context.read<ShellController>().go('katalog');
    }

    void openCalc() {
      if (role == Role.staf) {
        context.read<ShellController>().go('kalkulator');
      } else {
        pushPage(context, const CalculatorPage());
      }
    }

    return hkPage(context, [
      if (!desktop)
        PageHeader(
        title: 'Beranda',
        subtitle: storeName,
        actions: [
                const ThemeButton(),
                if (role == Role.admin) NeuIconButton(icon: Icons.settings_outlined, label: 'Pengaturan', onTap: () => showAdaptiveSheet(context, (ctx) => _SettingsSheet(home: context))),
                NeuIconButton(icon: Icons.person_outline, label: 'Profil', onTap: () => showAdaptiveSheet(context, (ctx) => _ProfileSheet(home: context))),
              ],
      ),
      CardGrid(
        minWidth: desktop ? 240 : 150,
        children: [
          _Stat('Unit tersedia', '${s.availableUnits}'),
          _Stat('Unit ada minus', '${defects.length}', warn: true, onTap: openMinus),
          if (money) ...[
            _Stat('Penjualan hari ini', rp(out.fold(0, (a, l) => a + l.total))),
            _Stat('Barang masuk hari ini', '${inn.fold(0, (a, l) => a + l.quantity)}'),
            _Stat('Barang keluar hari ini', '${out.fold(0, (a, l) => a + l.quantity)}'),
          ],
        ],
      ),
      const SectionTitle('Grafik'),
      if (money && desktop)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: WeeklyChart(store: s, money: money)),
            const SizedBox(width: 20),
            Expanded(flex: 2, child: PaymentDonut(store: s)),
          ],
        )
      else ...[
        WeeklyChart(store: s, money: money),
        if (money) ...[const SizedBox(height: 20), PaymentDonut(store: s)],
      ],
      const SectionTitle('Pintasan'),
      Row(
        children: [
          Expanded(child: _Shortcut(Icons.search, 'Cari Unit', () => context.read<ShellController>().go('katalog'))),
          const SizedBox(width: 14),
          Expanded(child: _Shortcut(Icons.calculate_outlined, 'Simulasi Cicilan', openCalc)),
        ],
      ),
      if (money) ...[
        const SectionTitle('Transaksi terakhir'),
        if (s.transactions.isEmpty) const EmptyNote('Belum ada transaksi.') else CardGrid(children: [for (final t in s.transactions.take(3)) TransactionCard(t)]),
      ] else ...[
        const SectionTitle('Perlu dicek kondisinya'),
        if (defects.isEmpty)
          const EmptyNote('Semua unit normal.')
        else
          CardGrid(children: [for (final d in defects) DeviceCard(d, onTap: () => pushPage(context, ProductDetailPage(d.id)))]),
      ],
    ]);
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.warn = false, this.onTap});
  final String label, value;
  final bool warn;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    return NeuBox(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(fit: BoxFit.scaleDown, child: CountUpText(value, style: hkText(context, size: 30, weight: FontWeight.w700, color: warn ? c.warn : c.text))),
          const SizedBox(height: 4),
          Text(label, style: hkText(context, size: 13, muted: true)),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => NeuBox(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
        child: Column(
          children: [
            Icon(icon, color: context.hk.primary, size: 28),
            const SizedBox(height: 10),
            Text(label, textAlign: TextAlign.center, style: hkText(context, size: 14, weight: FontWeight.w600)),
          ],
        ),
      );
}

class _ProfileSheet extends StatelessWidget {
  const _ProfileSheet({required this.home});
  final BuildContext home;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppStore>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(s.userName, style: hkText(context, size: 18, weight: FontWeight.w600)),
        Text(s.role?.label ?? '', style: hkText(context, size: 13, muted: true)),
        const SizedBox(height: 20),
        PrimaryButton('Keluar', icon: Icons.logout, danger: true, onPressed: () {
          Navigator.pop(context);
          endSession(home);
        }),
      ],
    );
  }
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({required this.home});
  final BuildContext home;

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Pengaturan', style: hkText(context, size: 18, weight: FontWeight.w600)),
          const SizedBox(height: 16),
          SoftButton('Kelola Akun Staf', icon: Icons.group_outlined, onPressed: () {
            Navigator.pop(context);
            pushPage(home, const StaffPage());
          }),
        ],
      );
}

// Dokumentasi: Halaman utama dashboard ringkasan data
