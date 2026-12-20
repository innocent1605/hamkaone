import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/app_store.dart';
import '../catalog/catalog_filter.dart';

/// Menyimpan menu yang sedang aktif di shell (mobile dan desktop memakai kunci yang sama).
class ShellController extends ChangeNotifier {
  String current = 'beranda';
  bool sidebarCollapsed = false;

  void toggleSidebar() {
    sidebarCollapsed = !sidebarCollapsed;
    notifyListeners();
  }

  void go(String key) {
    current = key;
    notifyListeners();
  }
}

void resetSession(BuildContext context) {
  context.read<CatalogFilter>().reset();
  context.read<ShellController>().go('beranda');
}

void endSession(BuildContext context) {
  resetSession(context);
  context.read<AppStore>().logout();
}
