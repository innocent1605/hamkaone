import 'package:flutter/material.dart';
import '../../models/transaction.dart';

class TransactionCard extends StatelessWidget {
  final Transaction tx;
  const TransactionCard(this.tx, {super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(title: Text('Transaksi #${tx.id}')),
    );
  }
}
