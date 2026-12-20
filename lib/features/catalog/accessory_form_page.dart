import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/app_store.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/neu.dart';
import '../../models/accessory.dart';

class AccessoryFormPage extends StatefulWidget {
  const AccessoryFormPage({super.key, this.accessory});
  final Accessory? accessory;

  @override
  State<AccessoryFormPage> createState() => _AccessoryFormPageState();
}

class _AccessoryFormPageState extends State<AccessoryFormPage> {
  final _name = TextEditingController();
  final _brand = TextEditingController();
  final _compat = TextEditingController();
  final _buy = TextEditingController();
  final _sell = TextEditingController();
  final _stock = TextEditingController(text: '1');
  String _type = accessoryTypes.first;

  @override
  void initState() {
    super.initState();
    final a = widget.accessory;
    if (a != null) {
      _name.text = a.name;
      _brand.text = a.brand;
      _compat.text = a.compatibility ?? '';
      _buy.text = rp(a.buyPrice);
      _sell.text = rp(a.sellPrice);
      _stock.text = '${a.stock}';
      _type = a.type;
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _brand, _compat, _buy, _sell, _stock]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim(), brand = _brand.text.trim();
    if (name.isEmpty || brand.isEmpty) return toast(context, 'Isi nama dan brand aksesoris');
    if (digits(_sell.text) <= 0) return toast(context, 'Isi harga jual');
    final store = context.read<AppStore>();
    final a = Accessory(
      id: widget.accessory?.id ?? 0,
      name: name,
      brand: brand,
      type: _type,
      compatibility: _compat.text.trim().isEmpty ? null : _compat.text.trim(),
      buyPrice: digits(_buy.text),
      sellPrice: digits(_sell.text),
      stock: digits(_stock.text),
    );
    if (widget.accessory == null) {
      store.addAccessory(a);
    } else {
      store.updateAccessory(a);
    }
    toast(context, widget.accessory == null ? 'Aksesoris ditambahkan' : 'Perubahan disimpan');
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(context, 'Hapus aksesoris?', '${widget.accessory!.name} akan dihapus dari Katalog.', 'Hapus', danger: true);
    if (!ok || !mounted) return;
    context.read<AppStore>().deleteAccessory(widget.accessory!.id);
    toast(context, 'Aksesoris dihapus');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.accessory != null;
    return hkPage(context, narrow: true, [
      PageHeader(title: edit ? 'Edit aksesoris' : 'Tambah aksesoris'),
      HkTextField(label: 'Nama aksesoris', controller: _name, hint: 'Contoh: Charger 20W'),
      HkTextField(label: 'Brand', controller: _brand, hint: 'Xiaomi, Baseus, ...'),
      Padding(padding: const EdgeInsets.only(top: 20, bottom: 10), child: Text('Jenis', style: hkText(context, size: 13, weight: FontWeight.w500, muted: true))),
      ChipSelect(options: accessoryTypes, value: _type, onChanged: (v) => setState(() => _type = v ?? _type)),
      HkTextField(label: 'Kompatibilitas (opsional)', controller: _compat, hint: 'Universal, iPhone, Type-C'),
      HkTextField(label: 'Harga modal', controller: _buy, money: true, hint: 'Rp 0'),
      HkTextField(label: 'Harga jual', controller: _sell, money: true, hint: 'Rp 0'),
      HkTextField(label: 'Jumlah stok', controller: _stock, number: true, maxLength: 4),
      const SizedBox(height: 24),
      PrimaryButton(edit ? 'Simpan perubahan' : 'Simpan aksesoris', onPressed: _save),
      if (edit) ...[
        const SizedBox(height: 12),
        SoftButton('Hapus aksesoris', icon: Icons.delete_outline, color: Theme.of(context).colorScheme.error, onPressed: _delete),
      ],
    ]);
  }
}
