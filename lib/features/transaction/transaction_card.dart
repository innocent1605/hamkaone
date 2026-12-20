import 'package:flutter/material.dart';

import '../../core/utils/format.dart';
import '../../core/widgets/neu.dart';
import '../../models/transaction.dart';

class TransactionCard extends StatelessWidget {
  const TransactionCard(this.t, {super.key, this.onTap});
  final Transaction t;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => NeuBox(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(t.title, style: hkText(context, size: 15, weight: FontWeight.w600))),
                const SizedBox(width: 10),
                Text(rp(t.totalAmount), style: hkText(context, size: 15, weight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Tag(t.isBuyback ? 'Buyback' : 'Penjualan', kind: t.isBuyback ? TagKind.second : TagKind.ok),
                Tag(t.paymentMethod),
                Tag(fmtDate(t.createdAt)),
              ],
            ),
          ],
        ),
      );
}
