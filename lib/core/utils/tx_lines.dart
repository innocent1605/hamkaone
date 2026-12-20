import '../../models/transaction.dart';

/// Satu baris barang dalam transaksi.
typedef TxLine = ({String name, int qty, int price});

final _noteRe = RegExp(r'^(.*) x(\d+) @ (\d+)$');
final _titleRe = RegExp(r'^(.*) x(\d+)$');

/// Rincian barang sebuah transaksi. Penjualan multi barang menyimpan rinciannya
/// di `notes`; transaksi lama atau satu barang dibaca dari judulnya.
List<TxLine> txLines(Transaction t) {
  final notes = t.notes;
  if (!t.isBuyback && notes != null) {
    final out = <TxLine>[];
    for (final raw in notes.split('\n')) {
      final m = _noteRe.firstMatch(raw.trim());
      if (m != null) out.add((name: m.group(1)!, qty: int.parse(m.group(2)!), price: int.parse(m.group(3)!)));
    }
    if (out.isNotEmpty) return out;
  }
  final m = t.isBuyback ? null : _titleRe.firstMatch(t.title);
  final qty = m == null ? 1 : int.parse(m.group(2)!);
  final name = m?.group(1) ?? t.title;
  return [(name: name, qty: qty, price: qty > 0 ? (t.totalAmount / qty).round() : t.totalAmount)];
}
