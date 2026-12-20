import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/neu.dart';

/// Staf dan Admin memperbarui catatan minus. Harga tidak bisa diubah dari sini.
class ConditionFormPage extends StatefulWidget {
  const ConditionFormPage(this.id, {super.key});
  final int id;

  @override
  State<ConditionFormPage> createState() => _ConditionFormPageState();
}

class _ConditionFormPageState extends State<ConditionFormPage> {
  late bool _ada;
  late bool _severe;
  String? _part;
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    final d = context.read<AppStore>().deviceById(widget.id);
    _ada = d?.hasDefect ?? false;
    _severe = d?.severeDefect ?? false;
    _note.text = d?.defectNotes ?? '';
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final note = _note.text.trim();
    if (_ada && _part == null && note.isEmpty) {
      toast(context, 'Pilih bagian minus atau isi catatan dulu');
      return;
    }
    context.read<AppStore>().setCondition(widget.id, _ada ? (note.isNotEmpty ? note : _part!.toLowerCase()) : null, _severe);
    toast(context, 'Kondisi unit diperbarui');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final d = context.watch<AppStore>().deviceById(widget.id);
    return hkPage(context, narrow: true, [
      PageHeader(title: 'Update kondisi', subtitle: d?.title),
      _label('Kondisi fisik unit'),
      Row(
        children: [
          Expanded(child: HkChip('Normal', selected: !_ada, onTap: () => setState(() => _ada = false))),
          const SizedBox(width: 12),
          Expanded(child: HkChip('Ada minus', selected: _ada, onTap: () => setState(() => _ada = true))),
        ],
      ),
      if (_ada) ...[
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
        HkTextField(label: 'Catatan minus', controller: _note, hint: 'Contoh: layar sedikit shadow di sudut kiri atas', maxLines: 3),
      ],
      const SizedBox(height: 16),
      Row(
        children: [
          Icon(Icons.lock_outline, size: 18, color: context.hk.muted),
          const SizedBox(width: 8),
          Expanded(child: Text('Perubahan kondisi langsung tampil di Katalog dan Beranda semua role.', style: hkText(context, size: 12.5, muted: true))),
        ],
      ),
      const SizedBox(height: 20),
      PrimaryButton('Simpan kondisi', onPressed: _save),
    ]);
  }

  Widget _label(String t) => Padding(padding: const EdgeInsets.only(top: 20, bottom: 10), child: Text(t, style: hkText(context, size: 13, weight: FontWeight.w500, muted: true)));
}
