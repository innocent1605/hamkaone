class Device {
  Device({
    required this.id,
    required this.category,
    required this.brand,
    required this.modelSeries,
    required this.storage,
    required this.networkStatus,
    required this.imeiStatus,
    required this.completeness,
    required this.condition,
    this.defectNotes,
    this.severeDefect = false,
    required this.buyPrice,
    required this.sellPrice,
    required this.stock,
    required this.createdAt,
  });

  int id;
  String category, brand, modelSeries, storage, networkStatus, imeiStatus, completeness, condition;
  String? defectNotes;
  bool severeDefect;
  int buyPrice, sellPrice, stock;
  DateTime createdAt;

  /// Kapasitas dalam angka untuk filter: `8/256GB` menghasilkan 256.
  int get storageGB {
    final m = RegExp(r'(\d+)\s*GB', caseSensitive: false).firstMatch(storage);
    return m == null ? 0 : int.parse(m.group(1)!);
  }

  bool get hasDefect => defectNotes != null && defectNotes!.trim().isNotEmpty;

  /// Daftar minus dari catatan, dipecah per koma (kecuali koma desimal),
  /// titik koma, baris baru, "dan", atau "&". Dipakai untuk label "+N" di kartu.
  List<String> get defects => hasDefect
      ? defectNotes!
          .split(RegExp(r'\s*(?:,(?!\d)|;|\n|\s+dan\s+|\s+&\s+)\s*', caseSensitive: false))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList()
      : const [];
  bool get isAvailable => stock > 0;
  String get title => '$modelSeries $storage';
  String get networkLabel => networkStatus == 'iBox' ? 'iBox / Resmi' : networkStatus;

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'brand': brand,
        'model': modelSeries,
        'storage': storage,
        'network': networkStatus,
        'imei': imeiStatus,
        'complete': completeness,
        'condition': condition,
        'defect': defectNotes,
        'severe': severeDefect,
        'buy': buyPrice,
        'sell': sellPrice,
        'stock': stock,
        'created': createdAt.millisecondsSinceEpoch,
      };

  factory Device.fromJson(Map<String, dynamic> j) => Device(
        id: j['id'] as int,
        category: j['category'] as String,
        brand: j['brand'] as String,
        modelSeries: j['model'] as String,
        storage: j['storage'] as String,
        networkStatus: j['network'] as String,
        imeiStatus: j['imei'] as String,
        completeness: j['complete'] as String,
        condition: j['condition'] as String,
        defectNotes: j['defect'] as String?,
        severeDefect: j['severe'] as bool,
        buyPrice: j['buy'] as int,
        sellPrice: j['sell'] as int,
        stock: j['stock'] as int,
        createdAt: DateTime.fromMillisecondsSinceEpoch(j['created'] as int),
      );
}
