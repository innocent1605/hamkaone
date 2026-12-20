import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/accessory.dart';
import '../../models/device.dart';
import '../../models/staff_account.dart';
import '../../models/stock_log.dart';
import '../../models/transaction.dart';
import '../constants/app_constants.dart';

/// Item yang bisa dijual di checkout (Device atau Aksesoris).
class SellItem {
  SellItem(this.key, this.name, this.price, this.stock,
      {this.device, this.accessory});
  final String key; // d<id> atau a<id>
  final String name;
  final int price, stock;
  final Device? device;
  final Accessory? accessory;
}

/// Sumber data tunggal aplikasi. Data disimpan sebagai JSON di penyimpanan
/// lokal perangkat; semua perubahan stok lewat satu method yang memeriksa dulu
/// lalu menerapkan, sehingga stok tidak pernah minus.
class AppStore extends ChangeNotifier {
  AppStore(this._prefs) {
    _load();
    _restoreSession();
    _loadLastPay();
  }

  static const _key = 'hamkaone_db_v1';
  static const _sessionKey = 'hamkaone_session_v1';
  static const _lastPayKey = 'hamkaone_last_pay';
  final SharedPreferences _prefs;

  List<Device> devices = [];
  List<Accessory> accessories = [];
  List<Transaction> transactions = []; // terbaru di depan
  List<StockLog> logs = []; // terbaru di depan
  List<StaffAccount> staff = [];
  int _nextId = 1;

  Role? role;
  String userName = '';
  int? sessionStaffId;
  String lastPaymentMethod = 'Cash';

  int _id() => _nextId++;

  // ---------- Autentikasi ----------

  /// Mengembalikan pesan error, atau null jika login berhasil.
  String? login(Role r, String pin) {
    if (r == Role.staf) {
      final match = staff.where((s) => s.pin == pin).toList();
      if (match.isEmpty) return 'PIN salah. Coba lagi.';
      if (!match.first.active) return 'Akun dinonaktifkan. Hubungi Admin.';
      userName = match.first.name;
      sessionStaffId = match.first.id;
    } else {
      if (pin != demoPin) return 'PIN salah. Coba lagi.';
      userName = r.short;
      sessionStaffId = null;
    }
    role = r;
    _saveSession();
    notifyListeners();
    return null;
  }

  void logout() {
    _prefs.remove(_sessionKey);
    role = null;
    userName = '';
    sessionStaffId = null;
    notifyListeners();
  }

  /// Session disimpan terpisah dari data DB, tanpa PIN, dan berlaku
  /// sampai logout (tidak kedaluwarsa).
  void _saveSession() {
    if (role == null) return;
    _prefs.setString(
      _sessionKey,
      jsonEncode({
        'role': role!.name,
        'userName': userName,
        'staffId': sessionStaffId,
        'loginAt': DateTime.now().toIso8601String(),
      }),
    );
  }

  /// Memulihkan login sebelumnya saat aplikasi dibuka lagi. Sesi Staf
  /// hanya dipulihkan jika akunnya masih ada dan aktif.
  void _restoreSession() {
    final raw = _prefs.getString(_sessionKey);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      Role? restored;
      for (final r in Role.values) {
        if (r.name == j['role']) restored = r;
      }
      if (restored == null) {
        throw const FormatException('role sesi tidak valid');
      }
      if (restored == Role.staf) {
        final id = j['staffId'] as int?;
        StaffAccount? match;
        for (final s in staff) {
          if (s.id == id) match = s;
        }
        if (match == null || !match.active) {
          _prefs.remove(_sessionKey);
          return;
        }
        sessionStaffId = match.id;
        userName = match.name;
      } else {
        sessionStaffId = null;
        userName = restored.short;
      }
      role = restored;
    } catch (_) {
      _prefs.remove(_sessionKey);
    }
  }

  /// Metode bayar terakhir yang berhasil dipakai, untuk preseleksi checkout.
  void _loadLastPay() {
    final v = _prefs.getString(_lastPayKey);
    if (v != null && paymentMethods.any((p) => p.$1 == v)) {
      lastPaymentMethod = v;
    }
  }

  // ---------- Turunan data ----------

  int get availableUnits => devices.fold(0, (a, d) => a + d.stock);
  List<Device> get defectDevices => devices.where((d) => d.hasDefect).toList();

  Device? deviceById(int id) {
    for (final d in devices) {
      if (d.id == id) return d;
    }
    return null;
  }

  Accessory? accessoryById(int id) {
    for (final a in accessories) {
      if (a.id == id) return a;
    }
    return null;
  }

  List<SellItem> get sellable => [
        for (final d in devices)
          if (d.stock > 0)
            SellItem('d${d.id}', d.title, d.sellPrice, d.stock, device: d),
        for (final a in accessories)
          if (a.stock > 0)
            SellItem('a${a.id}', a.name, a.sellPrice, a.stock, accessory: a),
      ];

  // ---------- Penjualan (atomic: periksa dulu, baru kurangi stok) ----------

  String? sell(String key, int qty, String pay) {
    if (qty < 1) return 'Jumlah minimal 1';
    final id = int.parse(key.substring(1));
    final String name;
    final int price;
    if (key.startsWith('d')) {
      final d = deviceById(id);
      if (d == null) return 'Item tidak ditemukan';
      if (qty > d.stock) return 'Stok tidak cukup (tersisa ${d.stock})';
      d.stock -= qty;
      name = d.title;
      price = d.sellPrice;
    } else {
      final a = accessoryById(id);
      if (a == null) return 'Item tidak ditemukan';
      if (qty > a.stock) return 'Stok tidak cukup (tersisa ${a.stock})';
      a.stock -= qty;
      name = a.name;
      price = a.sellPrice;
    }
    final now = DateTime.now();
    logs.insert(
        0,
        StockLog(
            id: _id(),
            itemId: key,
            itemName: name,
            direction: 'OUT',
            source: pay,
            quantity: qty,
            price: price,
            createdAt: now));
    transactions.insert(
      0,
      Transaction(
          id: _id(),
          type: 'SALE',
          paymentMethod: pay,
          totalAmount: qty * price,
          title: qty > 1 ? '$name x$qty' : name,
          createdAt: now),
    );
    lastPaymentMethod = pay;
    _prefs.setString(_lastPayKey, pay);
    _commit();
    return null;
  }

  /// Penjualan beberapa item sekaligus untuk satu pembeli: satu transaksi,
  /// satu catatan keluar per item. Semua stok diperiksa dulu; kalau ada satu
  /// yang kurang, tidak ada yang berubah. `sell` untuk satu item tetap utuh.
  String? sellCart(List<(String, int)> lines, String pay) {
    if (lines.isEmpty) return 'Struk masih kosong';
    final need = <String, int>{};
    for (final (key, qty) in lines) {
      if (qty < 1) return 'Jumlah minimal 1';
      need[key] = (need[key] ?? 0) + qty;
    }
    final info = <String, ({String name, int price})>{};
    for (final e in need.entries) {
      final id = int.tryParse(e.key.substring(1));
      if (id == null) return 'Item tidak ditemukan';
      if (e.key.startsWith('d')) {
        final d = deviceById(id);
        if (d == null) return 'Item tidak ditemukan';
        if (e.value > d.stock) return 'Stok ${d.title} tidak cukup (tersisa ${d.stock})';
        info[e.key] = (name: d.title, price: d.sellPrice);
      } else {
        final a = accessoryById(id);
        if (a == null) return 'Item tidak ditemukan';
        if (e.value > a.stock) return 'Stok ${a.name} tidak cukup (tersisa ${a.stock})';
        info[e.key] = (name: a.name, price: a.sellPrice);
      }
    }
    final now = DateTime.now();
    var total = 0;
    final parts = <String>[];
    final notes = <String>[];
    for (final e in need.entries) {
      final r = info[e.key]!;
      final id = int.parse(e.key.substring(1));
      if (e.key.startsWith('d')) {
        deviceById(id)!.stock -= e.value;
      } else {
        accessoryById(id)!.stock -= e.value;
      }
      logs.insert(
          0,
          StockLog(
              id: _id(),
              itemId: e.key,
              itemName: r.name,
              direction: 'OUT',
              source: pay,
              quantity: e.value,
              price: r.price,
              createdAt: now));
      total += e.value * r.price;
      parts.add(e.value > 1 ? '${r.name} x${e.value}' : r.name);
      notes.add('${r.name} x${e.value} @ ${r.price}');
    }
    transactions.insert(
      0,
      Transaction(
          id: _id(),
          type: 'SALE',
          paymentMethod: pay,
          totalAmount: total,
          title: parts.join(' + '),
          notes: parts.length > 1 ? notes.join('\n') : null,
          createdAt: now),
    );
    lastPaymentMethod = pay;
    _prefs.setString(_lastPayKey, pay);
    _commit();
    return null;
  }

  // ---------- CRUD Device ----------

  /// Unit baru. Restock biasa mencatat barang masuk; buyback juga membuat transaksi.
  void addDevice(Device d, {bool buyback = false}) {
    d.id = _id();
    d.createdAt = DateTime.now();
    devices.insert(0, d);
    logs.insert(
      0,
      StockLog(
          id: _id(),
          itemId: 'd${d.id}',
          itemName: d.title,
          direction: 'IN',
          source: buyback ? 'Buyback' : 'Restock',
          quantity: d.stock,
          price: d.buyPrice,
          createdAt: d.createdAt),
    );
    if (buyback) {
      transactions.insert(
        0,
        Transaction(
            id: _id(),
            type: 'BUYBACK',
            paymentMethod: 'Cash',
            totalAmount: d.buyPrice * d.stock,
            title: d.title,
            createdAt: d.createdAt),
      );
    }
    _commit();
  }

  void updateDevice(Device d) {
    final i = devices.indexWhere((x) => x.id == d.id);
    if (i < 0) return;
    final delta = d.stock - devices[i].stock;
    devices[i] = d;
    if (delta > 0) {
      logs.insert(
          0,
          StockLog(
              id: _id(),
              itemId: 'd${d.id}',
              itemName: d.title,
              direction: 'IN',
              source: 'Restock',
              quantity: delta,
              price: d.buyPrice,
              createdAt: DateTime.now()));
    }
    _commit();
  }

  void deleteDevice(int id) {
    devices.removeWhere((d) => d.id == id);
    _commit();
  }

  /// Dipakai Staf dan Admin untuk memperbarui catatan minus unit.
  void setCondition(int id, String? notes, bool severe) {
    final d = deviceById(id);
    if (d == null) return;
    d.defectNotes =
        (notes == null || notes.trim().isEmpty) ? null : notes.trim();
    d.severeDefect = d.hasDefect && severe;
    _commit();
  }

  // ---------- CRUD Aksesoris ----------

  void addAccessory(Accessory a) {
    a.id = _id();
    accessories.insert(0, a);
    logs.insert(
        0,
        StockLog(
            id: _id(),
            itemId: 'a${a.id}',
            itemName: a.name,
            direction: 'IN',
            source: 'Restock',
            quantity: a.stock,
            price: a.buyPrice,
            createdAt: DateTime.now()));
    _commit();
  }

  void updateAccessory(Accessory a) {
    final i = accessories.indexWhere((x) => x.id == a.id);
    if (i < 0) return;
    final delta = a.stock - accessories[i].stock;
    accessories[i] = a;
    if (delta > 0) {
      logs.insert(
          0,
          StockLog(
              id: _id(),
              itemId: 'a${a.id}',
              itemName: a.name,
              direction: 'IN',
              source: 'Restock',
              quantity: delta,
              price: a.buyPrice,
              createdAt: DateTime.now()));
    }
    _commit();
  }

  void deleteAccessory(int id) {
    accessories.removeWhere((a) => a.id == id);
    _commit();
  }

  // ---------- Akun staf ----------

  String? _pinError(String pin, {int? exceptId}) {
    if (!RegExp(r'^\d{4,6}$').hasMatch(pin)) {
      return 'PIN harus 4 sampai 6 digit angka';
    }
    if (pin == demoPin || staff.any((s) => s.pin == pin && s.id != exceptId)) {
      return 'PIN sudah dipakai, pilih PIN lain';
    }
    return null;
  }

  String? addStaff(String name, String pin) {
    if (name.trim().isEmpty) return 'Isi nama staf';
    final e = _pinError(pin);
    if (e != null) return e;
    staff.add(StaffAccount(id: _id(), name: name.trim(), pin: pin));
    _commit();
    return null;
  }

  String? changePin(int id, String pin) {
    final e = _pinError(pin, exceptId: id);
    if (e != null) return e;
    staff.firstWhere((s) => s.id == id).pin = pin;
    _commit();
    return null;
  }

  void toggleStaff(int id) {
    final s = staff.firstWhere((s) => s.id == id);
    s.active = !s.active;
    if (sessionStaffId == id && !s.active) {
      _prefs.remove(_sessionKey);
      role = null;
      userName = '';
      sessionStaffId = null;
    }
    _commit();
  }

  // ---------- Penyimpanan ----------

  void _commit() {
    _save();
    notifyListeners();
  }

  void _save() {
    _prefs.setString(
      _key,
      jsonEncode({
        'next': _nextId,
        'devices': devices.map((e) => e.toJson()).toList(),
        'accessories': accessories.map((e) => e.toJson()).toList(),
        'transactions': transactions.map((e) => e.toJson()).toList(),
        'logs': logs.map((e) => e.toJson()).toList(),
        'staff': staff.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        List<T> list<T>(String k, T Function(Map<String, dynamic>) f) =>
            (j[k] as List).map((e) => f(e as Map<String, dynamic>)).toList();
        _nextId = j['next'] as int;
        devices = list('devices', Device.fromJson);
        accessories = list('accessories', Accessory.fromJson);
        transactions = list('transactions', Transaction.fromJson);
        logs = list('logs', StockLog.fromJson);
        staff = list('staff', StaffAccount.fromJson);
        return;
      } catch (_) {
        // Data rusak: mulai ulang dari data contoh.
      }
    }
    _seed();
  }

  /// Data contoh dari mockup, tanggalnya dihitung relatif terhadap hari ini.
  void _seed() {
    final now = DateTime.now();
    DateTime ago(int days, [int hour = 10]) =>
        DateTime(now.year, now.month, now.day - days, hour);

    Device dev(
            String cat,
            String brand,
            String model,
            String storage,
            String net,
            String imei,
            String lengkap,
            String kondisi,
            int buy,
            int sell,
            int stock,
            int days,
            {String? minus,
            bool severe = false}) =>
        Device(
            id: _id(),
            category: cat,
            brand: brand,
            modelSeries: model,
            storage: storage,
            networkStatus: net,
            imeiStatus: imei,
            completeness: lengkap,
            condition: kondisi,
            defectNotes: minus,
            severeDefect: severe,
            buyPrice: buy,
            sellPrice: sell,
            stock: stock,
            createdAt: ago(days));

    devices = [
      dev('iPhone', 'Apple', 'iPhone 13 Pro', '256GB', 'iBox', 'Aktif permanen',
          'Fullset', 'Second', 10200000, 12500000, 1, 6,
          minus: 'layar sedikit shadow di sudut kiri atas'),
      dev('Android', 'Samsung', 'Galaxy S23 Ultra', '12/256GB', 'Resmi',
          'Aktif permanen', 'Fullset', 'Baru', 12000000, 14200000, 2, 9),
      dev('iPhone', 'Apple', 'iPhone 11', '64GB', 'Inter', 'Aktif 3 bulan',
          'Batangan', 'Second', 3900000, 4850000, 1, 12,
          minus: 'port charging longgar, baterai health 82%', severe: true),
      dev('Android', 'Xiaomi', 'Redmi Note 12', '8/256GB', 'Resmi',
          'Aktif permanen', 'Fullset', 'Baru', 2000000, 2350000, 3, 16),
      dev('Android', 'Samsung', 'Galaxy A54', '8/128GB', 'Resmi',
          'Aktif permanen', 'Fullset', 'Second', 3400000, 4100000, 1, 13),
      dev('iPhone', 'Apple', 'iPhone 12', '128GB', 'iBox', 'Aktif permanen',
          'Fullset', 'Second', 7400000, 8900000, 1, 14),
    ];

    Accessory acc(String name, String brand, String type, String compat,
            int sell, int stock) =>
        Accessory(
            id: _id(),
            name: name,
            brand: brand,
            type: type,
            compatibility: compat,
            buyPrice: (sell * 0.7).round(),
            sellPrice: sell,
            stock: stock);

    accessories = [
      acc('Charger 20W', 'Xiaomi', 'Charger', 'Type-C', 95000, 12),
      acc('Charger 33W GaN', 'Baseus', 'Charger', 'Universal', 185000, 6),
      acc('Kabel Data 1m', 'Xiaomi', 'Kabel Data', 'Type-C', 45000, 20),
      acc('Casing iPhone 13 Pro', 'Spigen', 'Casing', 'iPhone', 120000, 4),
      acc('Tempered Glass', 'Rexus', 'Tempered Glass', 'iPhone', 25000, 30),
      acc('Redmi Buds 4', 'Xiaomi', 'TWS', 'Universal', 299000, 5),
    ];

    StockLog log(String dir, int days, String name, String src, int qty,
            int price) =>
        StockLog(
            id: _id(),
            itemId: '-',
            itemName: name,
            direction: dir,
            source: src,
            quantity: qty,
            price: price,
            createdAt: ago(days, 11));

    logs = [
      log('OUT', 0, 'Charger 20W', 'Cash', 2, 95000),
      log('IN', 0, 'Kabel Data 1m', 'Restock', 10, 35000),
      log('OUT', 1, 'iPhone 13 Pro 256GB', 'Kredivo', 1, 12500000),
      log('OUT', 2, 'Redmi Note 12 8/256GB', 'Cash', 1, 2350000),
      log('OUT', 4, 'Galaxy A54 8/128GB', 'SPayLater', 1, 4100000),
      log('OUT', 4, 'Tempered Glass', 'Cash', 2, 25000),
      log('IN', 5, 'iPhone 13 Pro 256GB', 'Buyback', 1, 10200000),
      log('IN', 8, 'Galaxy S23 Ultra 12/256GB', 'Restock', 2, 12000000),
      log('IN', 11, 'iPhone 11 64GB', 'Buyback', 1, 3900000),
    ];

    Transaction trx(
            String type, int days, String title, String pay, int total) =>
        Transaction(
            id: _id(),
            type: type,
            paymentMethod: pay,
            totalAmount: total,
            title: title,
            createdAt: ago(days, 11));

    transactions = [
      trx('SALE', 0, 'Charger 20W x2', 'Cash', 190000),
      trx('SALE', 1, 'iPhone 13 Pro 256GB', 'Kredivo', 12500000),
      trx('SALE', 2, 'Redmi Note 12 8/256GB', 'Cash', 2350000),
      trx('SALE', 4, 'Galaxy A54 8/128GB', 'SPayLater', 4100000),
      trx('BUYBACK', 5, 'iPhone 13 Pro 256GB', 'Cash', 10200000),
    ];

    staff = [
      StaffAccount(id: _id(), name: 'Rina', pin: '4821'),
      StaffAccount(id: _id(), name: 'Dimas', pin: '135790'),
      StaffAccount(id: _id(), name: 'Sari', pin: '2468', active: false),
    ];
  }
}
