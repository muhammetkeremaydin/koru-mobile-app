import 'package:flutter_test/flutter_test.dart';
import 'package:koru/core/theme/theme_controller.dart';
import 'package:koru/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_local_store.dart';

void main() {
  testWidgets('app starts on the login screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = await ThemeController.load();
    await tester.pumpWidget(KoruApp(
      themeController: controller,
      store: FakeLocalStore(),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Koru'), findsOneWidget);
    expect(find.text('Kitap kulübünün defteri'), findsOneWidget);
    expect(find.text('Giriş yap'), findsOneWidget);
  });
}
