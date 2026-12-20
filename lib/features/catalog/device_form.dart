import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/app_store.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/neu.dart';
import '../../models/device.dart';

enum DeviceFormMode { add, edit }

/// Halaman Tambah / Edit unit (Admin).
class DeviceFormPage extends StatelessWidget {
  const DeviceFormPage({super.key, this.device});
  final Device? device;

  @override
  Widget build(BuildContext context) => hkPage(context, narrow: true, [
        PageHeader(title: device == null ? 'Tambah unit' : 'Edit unit'),
        DeviceForm(mode: device == null ? DeviceFormMode.add : DeviceFormMode.edit, device: device, onDone: () => Navigator.of(context).pop()),
      ]);
}

/// Form unit yang dipakai dua alur: tambah/restock dan edit.
/// Buyback punya halaman sendiri di `transaction/buyback_view.dart`.
class DeviceForm extends StatefulWidget {
  const DeviceForm({super.key, required this.mode, this.device, required this.onDone});
  final DeviceFormMode mode;
  final Device? device;
  final VoidCallback onDone;

  @override
  State<DeviceForm> createState() => _DeviceFormState();
}

class _DeviceFormState extends State<DeviceForm> {
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _storage = TextEditingController();
  final _buy = TextEditingController();
  final _sell = TextEditingController();
  final _stock = TextEditingController(text: '1');
  final _note = TextEditingController();
  String _category = 'iPhone', _network = 'iBox', _imei = 'Aktif permanen', _complete = 'Fullset', _condition = 'Baru';
  bool _hasMinus = false, _severe = false;
  String? _part;

  @override
  void initState() {
    super.initState();
    final d = widget.device;
    if (d != null) {
      _brand.text = d.brand;
      _model.text = d.modelSeries;
      _storage.text = d.storage;
      _buy.text = rp(d.buyPrice);
      _sell.text = rp(d.sellPrice);
      _stock.text = '${d.stock}';
      _note.text = d.defectNotes ?? '';
      _category = d.category;
      _network = d.networkStatus;
      _imei = d.imeiStatus;
      _complete = d.completeness;
      _condition = d.condition;
      _hasMinus = d.hasDefect;
      _severe = d.severeDefect;
    }
  }

  @override
  void dispose() {
    for (final c in [_brand, _model, _storage, _buy, _sell, _stock, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final brand = _brand.text.trim(), model = _model.text.trim(), storage = _storage.text.trim();
    final buy = digits(_buy.text), sell = digits(_sell.text);
    final stock = digits(_stock.text);
    void say(String m) => toast(context, m);

    if (brand.isEmpty || model.isEmpty || storage.isEmpty) return say('Lengkapi merk, tipe, dan penyimpanan');
    if (!RegExp(r'\d+\s*GB', caseSensitive: false).hasMatch(storage)) return say('Penyimpanan harus memuat angka dan GB, contoh 8/256GB');
    if (sell <= 0) return say('Isi harga jual');
    if (widget.mode == DeviceFormMode.add && stock < 1) return say('Jumlah stok minimal 1');

    String? notes;
    if (_hasMinus) {
      notes = _note.text.trim().isNotEmpty ? _note.text.trim() : _part?.toLowerCase();
      if (notes == null) return say('Pilih bagian minus atau isi catatan');
    }

    final store = context.read<AppStore>();
    final d = Device(
      id: widget.device?.id ?? 0,
      category: _category,
      brand: brand,
      modelSeries: model,
      storage: storage,
      networkStatus: _network,
      imeiStatus: _imei,
      completeness: _complete,
      condition: _condition,
      defectNotes: notes,
      severeDefect: _hasMinus && _severe,
      buyPrice: buy,
      sellPrice: sell,
      stock: stock,
      createdAt: widget.device?.createdAt ?? DateTime.now(),
    );
    switch (widget.mode) {
      case DeviceFormMode.add:
        store.addDevice(d);
        say('Unit ditambahkan dan tercatat sebagai barang masuk');
      case DeviceFormMode.edit:
        store.updateDevice(d);
        say('Perubahan disimpan');
    }
    widget.onDone();
  }

  Future<void> _delete() async {
    final d = widget.device!;
    final ok = await confirmDialog(context, 'Hapus unit?', '${d.title} akan dihapus dari Katalog.', 'Hapus', danger: true);
    if (!ok || !mounted) return;
    context.read<AppStore>().deleteDevice(d.id);
    toast(context, 'Unit dihapus');
    widget.onDone();
  }

  Widget _label(String t) => Padding(padding: const EdgeInsets.only(top: 20, bottom: 10), child: Text(t, style: hkText(context, size: 13, weight: FontWeight.w500, muted: true)));

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('Kategori'),
        ChipSelect(options: categories, value: _category, onChanged: (v) => setState(() => _category = v ?? _category)),
        HkTextField(label: 'Merk', controller: _brand, hint: 'Apple, Samsung, Xiaomi, ...'),
        HkTextField(label: 'Tipe & seri', controller: _model, hint: 'Contoh: iPhone 13 Pro'),
        HkTextField(label: 'Penyimpanan', controller: _storage, hint: 'Contoh: 256GB atau 8/256GB'),
        _label('Jaringan / garansi'),
        ChipSelect(options: networks, value: _network, onChanged: (v) => setState(() => _network = v ?? _network)),
        _label('Status IMEI'),
        ChipSelect(options: imeiStatuses, value: _imei, onChanged: (v) => setState(() => _imei = v ?? _imei)),
        _label('Kelengkapan'),
        ChipSelect(options: completenessOptions, value: _complete, onChanged: (v) => setState(() => _complete = v ?? _complete)),
        _label('Kondisi'),
        ChipSelect(options: conditions, value: _condition, onChanged: (v) => setState(() => _condition = v ?? _condition)),
        _label('Catatan minus'),
        Row(
          children: [
            Expanded(child: HkChip('Normal', selected: !_hasMinus, onTap: () => setState(() => _hasMinus = false))),
            const SizedBox(width: 12),
            Expanded(child: HkChip('Ada minus', selected: _hasMinus, onTap: () => setState(() => _hasMinus = true))),
          ],
        ),
        if (_hasMinus) ...[
          _label('Bagian yang minus'),
          ChipSelect(options: defectParts, value: _part, onChanged: (v) => setState(() => _part = v)),
          _label('Tingkat minus'),
          Row(
            children: [
              Expanded(child: HkChip('Ringan', selected: !_severe, onTap: () => setState(() => _severe = false))),
              const SizedBox(width: 12),
              Expanded(child: HkChip('Berat', selected: _severe, onTap: () => setState(() => _severe = true))),
            ],
          ),
          HkTextField(label: 'Catatan', controller: _note, hint: 'Contoh: layar sedikit shadow', maxLines: 2),
        ],
        HkTextField(label: 'Harga modal', controller: _buy, money: true, hint: 'Rp 0'),
        HkTextField(label: 'Harga jual', controller: _sell, money: true, hint: 'Rp 0'),
        HkTextField(label: 'Jumlah stok', controller: _stock, number: true, maxLength: 4),
        const SizedBox(height: 24),
        PrimaryButton(switch (widget.mode) { DeviceFormMode.add => 'Simpan unit', DeviceFormMode.edit => 'Simpan perubahan' }, onPressed: _save),
        if (widget.mode == DeviceFormMode.edit) ...[
          const SizedBox(height: 12),
          SoftButton('Hapus unit', icon: Icons.delete_outline, color: Theme.of(context).colorScheme.error, onPressed: _delete),
        ],
      ],
    );
  }
}
