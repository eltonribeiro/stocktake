// EasyStocktake - Testes de Widget
//
// Este arquivo contém testes básicos para verificar se o aplicativo
// está funcionando corretamente.

import 'package:flutter_test/flutter_test.dart';

import 'package:easy_stocktake/main.dart';

void main() {
  testWidgets('App loads correctly', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const EasyStocktakeApp());
    await tester.pumpAndSettle();

    // Verify that the app has loaded (login screen should be visible)
    expect(find.text('EasyStocktake'), findsWidgets);
  });
}
