class Installment {
  const Installment(this.perMonth, this.totalInstallment, this.totalPaid);
  final int perMonth;
  final int totalInstallment;
  final int totalPaid;
}

/// Bunga flat per bulan: total cicilan = (harga - DP) x (1 + bunga% x tenor).
Installment simulate({required int price, required int dp, required int tenor, required double ratePct}) {
  final paidDp = dp > price ? price : dp;
  final principal = price - paidDp;
  final total = (principal * (1 + ratePct / 100 * tenor)).round();
  return Installment(tenor == 0 ? 0 : (total / tenor).round(), total, total + paidDp);
}
