class Transaction {
  Transaction({
    required this.id,
    required this.type,
    required this.paymentMethod,
    required this.totalAmount,
    required this.title,
    this.notes,
    required this.createdAt,
  });

  final int id;
  final String type; // SALE atau BUYBACK
  final String paymentMethod; // Cash, Kredivo, SPayLater
  final int totalAmount;
  final String title; // ringkasan item, mis. "Charger 20W x2"
  final String? notes;
  final DateTime createdAt;

  bool get isBuyback => type == 'BUYBACK';

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'pay': paymentMethod,
        'total': totalAmount,
        'title': title,
        'notes': notes,
        'created': createdAt.millisecondsSinceEpoch,
      };

  factory Transaction.fromJson(Map<String, dynamic> j) => Transaction(
        id: j['id'] as int,
        type: j['type'] as String,
        paymentMethod: j['pay'] as String,
        totalAmount: j['total'] as int,
        title: j['title'] as String,
        notes: j['notes'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(j['created'] as int),
      );
}
