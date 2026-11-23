import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/core/theme/theme_controller.dart';
import 'package:koru/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('app starts on the style guide and switches theme',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = await ThemeController.load();
    await tester.pumpWidget(KoruApp(themeController: controller));

    expect(find.text('Koru'), findsOneWidget);
    expect(find.text('Kitap kulübünün defteri'), findsOneWidget);

    await tester.tap(find.byTooltip('Koyu tema'));
    await tester.pumpAndSettle();
    expect(controller.mode, ThemeMode.dark);
    expect(find.byTooltip('Açık tema'), findsOneWidget);
  });
}
