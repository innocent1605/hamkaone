import 'package:flutter/foundation.dart';

import '../../models/accessory.dart';
import '../../models/device.dart';

/// State pencarian dan filter Katalog. Semua kondisi digabung dengan AND.
/// Dipegang di level aplikasi supaya Beranda bisa membuka Katalog dengan
/// filter "Ada Minus".
class CatalogFilter extends ChangeNotifier {
  bool deviceTab = true;
  String query = '';
  String? category, network, condition, androidBrand, accType, accBrand;
  bool minusOnly = false;
  int? storageGB;
  int resetCount = 0; // berubah saat reset, dipakai untuk mengosongkan kolom cari

  /// Chip per kelompok; antar kelompok diberi sekat pemisah. "Android" dan
  /// "Penyimpanan" punya dropdown sendiri dan dibuat terpisah di halaman Katalog.
  static const chipGroups = [
    ['Semua', 'iPhone', 'Android'],
    ['iBox', 'Resmi', 'Inter', 'WiFi Only'],
    ['Baru', 'Second'],
    ['Ada Minus', 'Penyimpanan'],
  ];

  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  void reset() {
    query = '';
    category = network = condition = androidBrand = accType = accBrand = null;
    minusOnly = false;
    storageGB = null;
    resetCount++;
    notifyListeners();
  }

  /// Mengosongkan semua filter chip di tab aktif, tanpa menyentuh kolom cari.
  void clearChips() => update(() {
        if (deviceTab) {
          category = network = condition = androidBrand = null;
          minusOnly = false;
          storageGB = null;
        } else {
          accType = accBrand = null;
        }
      });

  void setCategory(String? v) => update(() {
        category = v;
        if (v != 'Android') androidBrand = null;
      });

  /// Pilih Android, dengan merek tertentu atau semua merek (null).
  void setAndroid(String? brand) => update(() {
        category = 'Android';
        androidBrand = brand;
      });

  void toggleChip(String l) => update(() {
        switch (l) {
          case 'Semua':
            category = network = condition = androidBrand = null;
            minusOnly = false;
            storageGB = null;
          case 'iPhone':
            category = category == l ? null : l;
            androidBrand = null;
          case 'iBox' || 'Resmi' || 'Inter' || 'WiFi Only':
            network = network == l ? null : l;
          case 'Baru' || 'Second':
            condition = condition == l ? null : l;
          case 'Ada Minus':
            minusOnly = !minusOnly;
        }
      });

  bool chipSelected(String l) => switch (l) {
        'Semua' => category == null && network == null && condition == null && !minusOnly && storageGB == null,
        'iPhone' => category == l,
        'Android' => category == 'Android',
        'iBox' || 'Resmi' || 'Inter' || 'WiFi Only' => network == l,
        'Baru' || 'Second' => condition == l,
        'Penyimpanan' => storageGB != null,
        _ => minusOnly,
      };

  List<String> activeLabels() => deviceTab
      ? [
          if (category != null) category!,
          if (androidBrand != null) androidBrand!,
          if (network != null) network!,
          if (condition != null) condition!,
          if (minusOnly) 'Ada minus',
          if (storageGB != null) '${storageGB}GB',
        ]
      : [if (accType != null) accType!, if (accBrand != null) accBrand!];

  List<Device> filterDevices(List<Device> all) {
    final q = query.trim().toLowerCase();
    return all.where((d) {
      if (q.isNotEmpty && !'${d.brand} ${d.modelSeries} ${d.storage}'.toLowerCase().contains(q)) return false;
      if (category != null && d.category != category) return false;
      if (androidBrand != null && d.brand.trim().toLowerCase() != androidBrand!.toLowerCase()) return false;
      if (network != null && d.networkStatus != network) return false;
      if (condition != null && d.condition != condition) return false;
      if (minusOnly && !d.hasDefect) return false;
      if (storageGB != null && d.storageGB != storageGB) return false;
      return true;
    }).toList();
  }

  List<Accessory> filterAccessories(List<Accessory> all) {
    final q = query.trim().toLowerCase();
    return all.where((a) {
      if (q.isNotEmpty && !'${a.name} ${a.brand} ${a.type}'.toLowerCase().contains(q)) return false;
      if (accType != null && a.type != accType) return false;
      if (accBrand != null && a.brand != accBrand) return false;
      return true;
    }).toList();
  }
}
