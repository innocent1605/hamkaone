import 'package:flutter_test/flutter_test.dart';
import 'package:hamkaone/core/utils/format.dart';
import 'package:hamkaone/core/utils/installment.dart';

void main() {
  test('cicilan flat: (harga - DP) x (1 + bunga x tenor) / tenor', () {
    final r = simulate(price: 12500000, dp: 2500000, tenor: 6, ratePct: 2.6);
    expect(r.totalInstallment, 11560000);
    expect(r.perMonth, 1926667);
    expect(r.totalPaid, 14060000);
  });

  test('DP lebih besar dari harga tidak membuat cicilan minus', () {
    expect(simulate(price: 1000000, dp: 2000000, tenor: 3, ratePct: 2).perMonth, 0);
  });

  test('format rupiah', () {
    expect(rp(12500000), 'Rp 12.500.000');
    expect(digits('Rp 95.000'), 95000);
  });
}
