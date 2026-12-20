import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/widgets/neu.dart';
import '../calculator/calculator_page.dart';
import '../catalog/catalog_page.dart';
import '../home/home_page.dart';
import '../report/report_page.dart';
import '../settings/staff_page.dart';
import '../transaction/history_panel.dart';
import '../transaction/transaction_page.dart';
import 'shell_controller.dart';

class _Nav {
  const _Nav(this.key, this.label, this.icon);
  final String key, label;
  final IconData icon;
}

const _beranda = _Nav('beranda', 'Beranda', Icons.home_outlined);
const _katalog = _Nav('katalog', 'Katalog', Icons.inventory_2_outlined);
const _transaksi = _Nav('transaksi', 'Transaksi', Icons.point_of_sale);
const _riwayat = _Nav('riwayat', 'Riwayat', Icons.receipt_long_outlined);
const _laporan = _Nav('laporan', 'Laporan', Icons.bar_chart_outlined);
const _kalkulator = _Nav('kalkulator', 'Kalkulator', Icons.calculate_outlined);
const _adminExtra = [_Nav('staf', 'Kelola Akun Staf', Icons.group_outlined)];

/// Menu bawah maksimal 4 item (flow.md bagian 3).
List<_Nav> _menu(Role r) => switch (r) {
      Role.owner => const [_beranda, _katalog, _riwayat, _laporan],
      Role.admin => const [_beranda, _katalog, _transaksi, _laporan],
      Role.staf => const [_beranda, _katalog, _kalkulator],
    };

Widget _pageFor(String key) => switch (key) {
      'katalog' => const CatalogPage(),
      'transaksi' => const TransactionPage(),
      'riwayat' => const HistoryPage(),
      'laporan' => const ReportPage(),
      'kalkulator' => const CalculatorPage(),
      'staf' => const StaffPage(),
      _ => const HomePage(),
    };

/// Satu kerangka untuk semua role: >= 900 dp memakai sidebar, di bawahnya bottom navigation.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final role = context.select<AppStore, Role?>((s) => s.role);
    if (role == null) return const SizedBox.shrink();
    final shell = context.watch<ShellController>();
    final desktop = context.isDesktop;
    final items = [..._menu(role), if (desktop && role == Role.admin) ..._adminExtra];
    final i = items.indexWhere((n) => n.key == shell.current).clamp(0, items.length - 1).toInt();
    final body = KeyedSubtree(key: ValueKey(items[i].key), child: _pageFor(items[i].key));

    if (desktop) {
      return Scaffold(
        body: Row(
          children: [
            _Sidebar(items: items, selected: i, collapsed: shell.sidebarCollapsed),
            Expanded(
              child: Column(
                children: [
                  _TopBar(title: items[i].label),
                  Expanded(child: body),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (n) => context.read<ShellController>().go(items[n].key),
        destinations: [for (final n in items) NavigationDestination(icon: Icon(n.icon), label: n.label)],
      ),
    );
  }
}

/// Bar atas desktop: tombol sembunyikan sidebar + toggle tema kecil.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final collapsed = context.watch<ShellController>().sidebarCollapsed;
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
      child: Row(
        children: [
          IconButton(
            tooltip: collapsed ? 'Tampilkan sidebar' : 'Sembunyikan sidebar',
            icon: Icon(collapsed ? Icons.menu : Icons.menu_open, color: c.muted),
            onPressed: () => context.read<ShellController>().toggleSidebar(),
          ),
          const SizedBox(width: 8),
          Text(title, style: hkText(context, size: 16, weight: FontWeight.w600)),
          Container(width: 1, height: 18, margin: const EdgeInsets.symmetric(horizontal: 14), color: c.line),
          Expanded(child: Text(storeName, maxLines: 1, overflow: TextOverflow.ellipsis, style: hkText(context, size: 13, muted: true))),
          const _ThemeToggle(),
        ],
      ),
    );
  }
}

class _ThemeToggle extends StatelessWidget {
  const _ThemeToggle();

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: dark ? 'Mode terang' : 'Mode gelap',
      visualDensity: VisualDensity.compact,
      iconSize: 20,
      icon: Icon(dark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined, color: dark ? c.warn : c.primary),
      onPressed: () => context.read<ThemeController>().set(dark ? ThemeMode.light : ThemeMode.dark),
    );
  }
}




/// Sidebar ringkas: merek di atas, menu rata tanpa kotak (hanya item aktif
/// yang cekung), profil + keluar di satu baris bawah.
class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.items, required this.selected, required this.collapsed});
  final List<_Nav> items;
  final int selected;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final store = context.watch<AppStore>();
    final name = store.userName.isEmpty ? 'User' : store.userName;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: collapsed ? 76 : 228,
      decoration: BoxDecoration(color: c.bg, border: Border(right: BorderSide(color: c.line))),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Merek: tinggi disamakan dengan top bar agar garisnya sejajar.
            Container(
              height: 56,
              padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 20),
              alignment: collapsed ? Alignment.center : Alignment.centerLeft,
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(8)),
                    child: Text('H', style: TextStyle(color: c.bg, fontWeight: FontWeight.w800, fontSize: 15)),
                  ),
                  if (!collapsed) ...[
                    const SizedBox(width: 10),
                    Text('HamkaOne', style: hkText(context, size: 16, weight: FontWeight.w700)),
                  ],
                ],
              ),
            ),
            if (!collapsed)
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
                child: Text('MENU', style: hkText(context, size: 11, weight: FontWeight.w600, muted: true).copyWith(letterSpacing: 1.2)),
              )
            else
              const SizedBox(height: 16),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (var n = 0; n < items.length; n++)
                    _NavTile(
                      icon: items[n].icon,
                      label: items[n].label,
                      selected: n == selected,
                      collapsed: collapsed,
                      onTap: () => context.read<ShellController>().go(items[n].key),
                    ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 16, vertical: 14),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
              child: collapsed
                  ? IconButton(tooltip: 'Keluar', icon: Icon(Icons.logout, color: c.bad, size: 20), onPressed: () => endSession(context))
                  : Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: c.primary.withAlpha(40),
                          child: Text(name.substring(0, 1).toUpperCase(), style: TextStyle(color: c.primary, fontWeight: FontWeight.w700, fontSize: 13)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: hkText(context, size: 13, weight: FontWeight.w600)),
                              Text(store.role?.label ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: hkText(context, size: 11, muted: true)),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Keluar',
                          visualDensity: VisualDensity.compact,
                          icon: Icon(Icons.logout, color: c.muted, size: 18),
                          onPressed: () => endSession(context),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavTile extends StatefulWidget {
  const _NavTile({required this.icon, required this.label, required this.selected, required this.collapsed, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected, collapsed;
  final VoidCallback onTap;

  @override
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final sel = widget.selected;
    final color = sel ? c.primary : (_hover ? c.text : c.muted);
    final row = widget.collapsed
        ? Center(child: Icon(widget.icon, color: color, size: 20))
        : Row(
            children: [
              Icon(widget.icon, color: color, size: 19),
              const SizedBox(width: 12),
              Expanded(
                child: Text(widget.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: color, fontSize: 13.5, fontWeight: sel ? FontWeight.w600 : FontWeight.w500)),
              ),
            ],
          );
    final pad = EdgeInsets.symmetric(horizontal: widget.collapsed ? 0 : 12, vertical: 11);
    final tile = Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: sel
            ? NeuBox(radius: 10, selected: true, padding: pad, onTap: widget.onTap, child: row)
            : GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onTap,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  padding: pad,
                  decoration: BoxDecoration(
                    color: _hover ? c.line.withAlpha(90) : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: row,
                ),
              ),
      ),
    );
    return widget.collapsed ? Tooltip(message: widget.label, child: tile) : tile;
  }
}
