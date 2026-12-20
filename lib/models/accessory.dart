class Accessory {
  Accessory({
    required this.id,
    required this.name,
    required this.brand,
    required this.type,
    this.compatibility,
    required this.buyPrice,
    required this.sellPrice,
    required this.stock,
  });

  int id;
  String name, brand, type;
  String? compatibility;
  int buyPrice, sellPrice, stock;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'brand': brand,
        'type': type,
        'compat': compatibility,
        'buy': buyPrice,
        'sell': sellPrice,
        'stock': stock,
      };

  factory Accessory.fromJson(Map<String, dynamic> j) => Accessory(
        id: j['id'] as int,
        name: j['name'] as String,
        brand: j['brand'] as String,
        type: j['type'] as String,
        compatibility: j['compat'] as String?,
        buyPrice: j['buy'] as int,
        sellPrice: j['sell'] as int,
        stock: j['stock'] as int,
      );
}
