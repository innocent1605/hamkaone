import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/anim.dart';
import '../../core/widgets/neu.dart';
import 'accessory_form_page.dart';
import 'catalog_filter.dart';
import 'device_form.dart';
import 'product_card.dart';
import 'product_detail_page.dart';

class CatalogPage extends StatelessWidget {
  const CatalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>();
    final f = context.watch<CatalogFilter>();
    final isAdmin = s.role == Role.admin;
    final devs = f.filterDevices(s.devices);
    final accs = f.filterAccessories(s.accessories);
    final labels = f.activeLabels();

    return hkPage(context, [
      PageHeader(
        title: 'Katalog',
        subtitle: f.deviceTab ? '${devs.length} unit' : '${accs.length} aksesoris',
        actions: [
          if (isAdmin)
            NeuIconButton(
              icon: Icons.add,
              label: 'Tambah produk',
              onTap: () => pushPage(context, f.deviceTab ? const DeviceFormPage() : const AccessoryFormPage()),
            ),
        ],
      ),
      _SearchBox(key: ValueKey(f.resetCount)),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(child: HkChip('Device', selected: f.deviceTab, onTap: () => f.update(() => f.deviceTab = true))),
          const SizedBox(width: 12),
          Expanded(child: HkChip('Aksesoris', selected: !f.deviceTab, onTap: () => f.update(() => f.deviceTab = false))),
        ],
      ),
      _FilterBar(store: s, filter: f),
      if (labels.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            children: [
              Expanded(child: Wrap(spacing: 8, runSpacing: 8, children: [for (final l in labels) Tag(l, kind: TagKind.second)])),
              TextButton(onPressed: f.reset, child: const Text('Reset')),
            ],
          ),
        ),
      if (f.deviceTab)
        devs.isEmpty
            ? const EmptyNote('Tidak ditemukan. Coba kata kunci atau filter lain.')
            : CardGrid(children: [for (final (i, d) in devs.indexed) AppearIn(key: ValueKey('d${f.deviceTab}-$i'), index: i, child: DeviceCard(d, onTap: () => pushPage(context, ProductDetailPage(d.id))))])
      else
        accs.isEmpty
            ? const EmptyNote('Tidak ditemukan. Coba kata kunci atau filter lain.')
            : CardGrid(
                children: [
                  for (final (i, a) in accs.indexed)
                    AppearIn(
                      key: ValueKey('a${f.deviceTab}-$i'),
                      index: i,
                      child: AccessoryCard(a, onTap: isAdmin ? () => pushPage(context, AccessoryFormPage(accessory: a)) : null),
                    ),
                ],
              ),
    ]);
  }
}

class _SearchBox extends StatefulWidget {
  const _SearchBox({super.key});

  @override
  State<_SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<_SearchBox> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: context.read<CatalogFilter>().query);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = context.read<CatalogFilter>();
    return NeuBox(
      inset: true,
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: TextField(
        controller: _ctrl,
        onChanged: (v) => f.update(() => f.query = v),
        style: hkText(context, size: 15),
        decoration: InputDecoration(
          border: InputBorder.none,
          icon: Icon(Icons.search, color: context.hk.muted),
          hintText: f.deviceTab ? 'Cari merk, tipe, seri, atau penyimpanan' : 'Cari nama, brand, atau jenis',
          hintStyle: TextStyle(color: context.hk.muted),
        ),
      ),
    );
  }
}

const _clearKey = '__clear__';

/// Baris chip filter. Chip Android, Penyimpanan, dan Brand (aksesoris) membuka
/// dropdown; pilihannya diambil dari data yang ada, jadi bertambah sendiri
/// saat Admin menambah produk.
class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.store, required this.filter});
  final AppStore store;
  final CatalogFilter filter;

  static List<String> _distinct(Iterable<String> v) {
    final seen = <String, String>{};
    for (final x in v) {
      final t = x.trim();
      if (t.isNotEmpty) seen.putIfAbsent(t.toLowerCase(), () => t);
    }
    return seen.values.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  @override
  Widget build(BuildContext context) {
    final f = filter;
    final s = store;
    final List<List<Widget>> groups;

    if (f.deviceTab) {
      final brands = _distinct(s.devices.where((d) => d.category == 'Android').map((d) => d.brand));
      final gbs = (s.devices.map((d) => d.storageGB).where((g) => g > 0).toSet().toList()..sort());

      Widget chip(String l) => switch (l) {
            'Android' => _DropChip(
                label: f.androidBrand == null ? 'Android' : 'Android · ${f.androidBrand}',
                selected: f.chipSelected('Android'),
                allLabel: 'Semua Android',
                options: brands,
                current: f.androidBrand,
                showClear: f.category == 'Android',
                onPick: (v) => v == _clearKey ? f.setCategory(null) : f.setAndroid(v),
              ),
            'Penyimpanan' => _DropChip(
                label: f.storageGB == null ? 'Penyimpanan' : '${f.storageGB}GB',
                selected: f.chipSelected('Penyimpanan'),
                options: [for (final g in gbs) '${g}GB'],
                current: f.storageGB == null ? null : '${f.storageGB}GB',
                showClear: f.storageGB != null,
                onPick: (v) => f.update(() => f.storageGB = v == _clearKey || v == null ? null : int.parse(v.replaceAll('GB', ''))),
              ),
            _ => HkChip(l, selected: f.chipSelected(l), onTap: () => f.toggleChip(l)),
          };

      groups = [
        for (final g in CatalogFilter.chipGroups) [for (final l in g) chip(l)],
      ];
    } else {
      final types = _distinct(s.accessories.map((a) => a.type));
      final brands = _distinct(s.accessories.map((a) => a.brand));
      groups = [
        [
          HkChip('Semua', selected: f.accType == null && f.accBrand == null, onTap: f.clearChips),
          for (final t in types) HkChip(t, selected: f.accType == t, onTap: () => f.update(() => f.accType = f.accType == t ? null : t)),
        ],
        [
          _DropChip(
            label: f.accBrand == null ? 'Brand' : f.accBrand!,
            selected: f.accBrand != null,
            options: brands,
            current: f.accBrand,
            showClear: f.accBrand != null,
            onPick: (v) => f.update(() => f.accBrand = v == _clearKey ? null : v),
          ),
        ],
      ];
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (var g = 0; g < groups.length; g++) ...[
            if (g > 0) const _Sep(),
            for (final c in groups[g]) Padding(padding: const EdgeInsets.only(right: 10), child: c),
          ],
        ],
      ),
    );
  }
}

/// Sekat vertikal antar kelompok chip.
class _Sep extends StatelessWidget {
  const _Sep();

  @override
  Widget build(BuildContext context) => Container(
        width: 2,
        height: 28,
        margin: const EdgeInsets.only(left: 4, right: 14),
        decoration: BoxDecoration(color: context.hk.line, borderRadius: BorderRadius.circular(2)),
      );
}

/// Chip yang membuka dropdown tepat di bawahnya.
class _DropChip extends StatelessWidget {
  const _DropChip({
    required this.label,
    required this.selected,
    required this.options,
    required this.onPick,
    this.current,
    this.allLabel,
    this.showClear = false,
  });

  final String label;
  final bool selected, showClear;
  final List<String> options;
  final String? current, allLabel;
  final ValueChanged<String?> onPick; // null = semua (tanpa merek)

  Future<void> _open(BuildContext context) async {
    final hk = context.hk;
    final box = context.findRenderObject() as RenderBox;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        box.localToGlobal(Offset(0, box.size.height + 6), ancestor: overlay),
        box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    PopupMenuItem<String> item(String value, String text, {bool on = false, Color? color}) => PopupMenuItem<String>(
          value: value,
          child: Row(
            children: [
              Expanded(child: Text(text, style: hkText(context, size: 14, weight: on ? FontWeight.w700 : FontWeight.w500, color: color ?? (on ? hk.primary : hk.text)))),
              if (on) Icon(Icons.check, size: 18, color: hk.primary),
            ],
          ),
        );

    final picked = await showMenu<String>(
      context: context,
      position: position,
      color: hk.bg,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: hk.line)),
      constraints: const BoxConstraints(minWidth: 170, maxHeight: 360),
      items: [
        if (allLabel != null) item(_allValue, allLabel!, on: selected && current == null),
        if (options.isEmpty && allLabel == null) PopupMenuItem<String>(enabled: false, child: Text('Belum ada data', style: hkText(context, size: 14, muted: true))),
        for (final o in options) item(o, o, on: o == current),
        if (showClear) item(_clearKey, 'Hapus filter', color: hk.bad),
      ],
    );
    if (picked == null) return;
    onPick(picked == _allValue ? null : picked);
  }

  static const _allValue = '__all__';

  @override
  Widget build(BuildContext context) => Builder(
        builder: (ctx) => HkChip(label, selected: selected, dropdown: true, onTap: () => _open(ctx)),
      );
}
