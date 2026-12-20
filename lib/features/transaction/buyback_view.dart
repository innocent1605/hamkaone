import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/neu.dart';
import '../../models/device.dart';

/// Tab Buyback: toko menebus unit dari pelanggan. Tiga langkah (unit, kondisi,
/// harga) dengan hitungan untung langsung. Unit masuk Katalog sebagai Second.
class BuybackView extends StatefulWidget {
  const BuybackView({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<BuybackView> createState() => _BuybackViewState();
}

class _BuybackViewState extends State<BuybackView> {
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _storage = TextEditingController();
  final _buy = TextEditingController();
  final _sell = TextEditingController();
  final _note = TextEditingController();
  String _category = 'iPhone', _network = 'iBox', _imei = 'Aktif permanen', _complete = 'Fullset';
  bool _hasMinus = false, _severe = false;
  String? _part;

  @override
  void dispose() {
    for (final c in [_brand, _model, _storage, _buy, _sell, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final brand = _brand.text.trim(), model = _model.text.trim(), storage = _storage.text.trim();
    final buy = digits(_buy.text), sell = digits(_sell.text);
    void say(String m) => toast(context, m);

    if (brand.isEmpty || model.isEmpty || storage.isEmpty) return say('Lengkapi merk, tipe, dan penyimpanan');
    if (!RegExp(r'\d+\s*GB', caseSensitive: false).hasMatch(storage)) return say('Penyimpanan harus memuat angka dan GB, contoh 8/256GB');
    if (buy <= 0) return say('Isi harga beli dari konsumen');
    if (sell <= 0) return say('Isi harga jual');
    String? notes;
    if (_hasMinus) {
      notes = _note.text.trim().isNotEmpty ? _note.text.trim() : _part?.toLowerCase();
      if (notes == null) return say('Pilih bagian minus atau isi catatan');
    }

    final d = Device(
      id: 0,
      category: _category,
      brand: brand,
      modelSeries: model,
      storage: storage,
      networkStatus: _network,
      imeiStatus: _imei,
      completeness: _complete,
      condition: 'Second',
      defectNotes: notes,
      severeDefect: _hasMinus && _severe,
      buyPrice: buy,
      sellPrice: sell,
      stock: 1,
      createdAt: DateTime.now(),
    );
    final ok = await confirmDialog(
      context,
      'Tebus unit ini?',
      '${d.title}\nDibayar ke pelanggan ${rp(buy)}\nDijual lagi ${rp(sell)}',
      'Tebus',
    );
    if (!ok || !mounted) return;
    context.read<AppStore>().addDevice(d, buyback: true);
    HapticFeedback.mediumImpact();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _TebusDialog(title: d.title, paid: buy),
    );
    if (!mounted) return;
    widget.onDone();
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 10),
        child: Text(t, style: hkText(context, size: 13, weight: FontWeight.w500, muted: true)),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final buy = digits(_buy.text), sell = digits(_sell.text);
    final margin = sell - buy;
    final pct = buy > 0 ? (margin * 100 / buy).round() : 0;
    final recent = context.watch<AppStore>().transactions.where((t) => t.isBuyback).take(3).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NeuBox(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              NeuBox(radius: 18, padding: EdgeInsets.zero, child: SizedBox(width: 56, height: 56, child: Icon(Icons.swap_horiz, color: c.second, size: 28))),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tebus unit dari pelanggan', style: hkText(context, size: 18, weight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('Isi tiga langkah. Unit masuk Katalog sebagai Second dan tercatat sebagai uang keluar.', style: hkText(context, size: 12.5, muted: true)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Step(
          number: 1,
          title: 'Unit yang ditebus',
          children: [
            _label('Kategori'),
            ChipSelect(options: categories, value: _category, onChanged: (v) => setState(() => _category = v ?? _category)),
            HkTextField(label: 'Merk', controller: _brand, hint: 'Apple, Samsung, Xiaomi, ...'),
            HkTextField(label: 'Tipe & seri', controller: _model, hint: 'Contoh: iPhone 13 Pro'),
            HkTextField(label: 'Penyimpanan', controller: _storage, hint: 'Contoh: 256GB atau 8/256GB'),
          ],
        ),
        const SizedBox(height: 16),
        _Step(
          number: 2,
          title: 'Kondisi unit',
          children: [
            _label('Jaringan / garansi'),
            ChipSelect(options: networks, value: _network, onChanged: (v) => setState(() => _network = v ?? _network)),
            _label('Status IMEI'),
            ChipSelect(options: imeiStatuses, value: _imei, onChanged: (v) => setState(() => _imei = v ?? _imei)),
            _label('Kelengkapan'),
            ChipSelect(options: completenessOptions, value: _complete, onChanged: (v) => setState(() => _complete = v ?? _complete)),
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
          ],
        ),
        const SizedBox(height: 16),
        _Step(
          number: 3,
          title: 'Harga',
          children: [
            HkTextField(label: 'Harga beli dari konsumen', controller: _buy, money: true, hint: 'Rp 0', onChanged: (_) => setState(() {})),
            HkTextField(label: 'Harga jual', controller: _sell, money: true, hint: 'Rp 0', onChanged: (_) => setState(() {})),
            const SizedBox(height: 18),
            NeuBox(
              inset: true,
              radius: 16,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Dibayar ke pelanggan', style: hkText(context, size: 12.5, muted: true)),
                        const SizedBox(height: 4),
                        FittedBox(fit: BoxFit.scaleDown, child: Text(rp(buy), style: hkText(context, size: 18, weight: FontWeight.w700, color: c.second))),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 40, margin: const EdgeInsets.symmetric(horizontal: 14), color: c.line),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(buy > 0 && sell > 0 ? 'Estimasi untung · $pct%' : 'Estimasi untung', style: hkText(context, size: 12.5, muted: true)),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(buy > 0 && sell > 0 ? rp(margin) : 'Rp 0', style: hkText(context, size: 18, weight: FontWeight.w700, color: buy > 0 && sell > 0 && margin <= 0 ? c.bad : c.ok)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (buy > 0 && sell > 0 && margin <= 0) ...[
              const SizedBox(height: 12),
              const WarnBox('Harga jual tidak lebih tinggi dari harga beli. Unit ini akan rugi.'),
            ],
          ],
        ),
        const SizedBox(height: 20),
        PrimaryButton('Tebus unit ini', icon: Icons.swap_horiz, onPressed: _save),
        if (recent.isNotEmpty) ...[
          const SectionTitle('Buyback terakhir'),
          for (final t in recent)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: NeuBox(
                inset: true,
                radius: 14,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Icon(Icons.swap_horiz, size: 18, color: c.second),
                    const SizedBox(width: 10),
                    Expanded(child: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: hkText(context, size: 14, weight: FontWeight.w600))),
                    const SizedBox(width: 8),
                    Text(fmtDate(t.createdAt), style: hkText(context, size: 12, muted: true)),
                    const SizedBox(width: 10),
                    Text(rp(t.totalAmount), style: hkText(context, size: 13.5, weight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}

/// Kartu langkah bernomor.
class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.children});
  final int number;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final onPrimary = Theme.of(context).brightness == Brightness.dark ? const Color(0xFF0B1220) : Colors.white;
    return NeuBox(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                child: Text('$number', style: TextStyle(color: onPrimary, fontWeight: FontWeight.w800, fontSize: 14)),
              ),
              const SizedBox(width: 12),
              Text(title, style: hkText(context, size: 16, weight: FontWeight.w700)),
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}

/// Layar setelah buyback tersimpan: cap DITEBUS jatuh ke layar.
class _TebusDialog extends StatelessWidget {
  const _TebusDialog({required this.title, required this.paid});
  final String title;
  final int paid;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final still = MediaQuery.disableAnimationsOf(context);
    return Dialog(
      backgroundColor: c.bg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 96,
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: still ? 1.0 : 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.easeOutBack,
                    builder: (_, v, child) => Opacity(
                      opacity: v.clamp(0.0, 1.0).toDouble(),
                      child: Transform.rotate(angle: 0.12, child: Transform.scale(scale: 2.4 - 1.4 * v, child: child)),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(border: Border.all(color: c.second, width: 4), borderRadius: BorderRadius.circular(12)),
                      child: Text('DITEBUS', style: TextStyle(color: c.second, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 3)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(title, textAlign: TextAlign.center, style: hkText(context, size: 17, weight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('Bayar ke pelanggan ${rp(paid)}', textAlign: TextAlign.center, style: hkText(context, size: 14, muted: true)),
              const SizedBox(height: 4),
              Text('Unit masuk Katalog sebagai Second.', textAlign: TextAlign.center, style: hkText(context, size: 12.5, muted: true)),
              const SizedBox(height: 24),
              PrimaryButton('Selesai', onPressed: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }
}
