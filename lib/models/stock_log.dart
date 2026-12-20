class StockLog {
  StockLog({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.direction,
    required this.source,
    required this.quantity,
    required this.price,
    required this.createdAt,
  });

  final int id;
  final String itemId; // d<id> untuk Device, a<id> untuk Accessory
  final String itemName;
  final String direction; // IN atau OUT
  final String source; // Restock, Buyback, atau metode bayar (Cash/Kredivo/SPayLater)
  final int quantity;
  final int price;
  final DateTime createdAt;

  int get total => quantity * price;

  Map<String, dynamic> toJson() => {
        'id': id,
        'item': itemId,
        'name': itemName,
        'dir': direction,
        'src': source,
        'qty': quantity,
        'price': price,
        'created': createdAt.millisecondsSinceEpoch,
      };

  factory StockLog.fromJson(Map<String, dynamic> j) => StockLog(
        id: j['id'] as int,
        itemId: j['item'] as String,
        itemName: j['name'] as String,
        direction: j['dir'] as String,
        source: j['src'] as String,
        quantity: j['qty'] as int,
        price: j['price'] as int,
        createdAt: DateTime.fromMillisecondsSinceEpoch(j['created'] as int),
      );
}
