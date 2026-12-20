import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hamkaone/core/services/app_store.dart';
import 'package:hamkaone/core/theme/theme_controller.dart';
import 'package:hamkaone/features/catalog/catalog_filter.dart';
import 'package:hamkaone/features/shell/shell_controller.dart';
import 'package:hamkaone/main.dart';

void main() {
  testWidgets('HamkaOneApp smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppStore(prefs)),
          ChangeNotifierProvider(create: (_) => ThemeController(prefs)),
          ChangeNotifierProvider(create: (_) => ShellController()),
          ChangeNotifierProvider(create: (_) => CatalogFilter()),
        ],
        child: const HamkaOneApp(),
      ),
    );

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
