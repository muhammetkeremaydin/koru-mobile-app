import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/core/theme/theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('starts with the system theme', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = await ThemeController.load();
    expect(controller.mode, ThemeMode.system);
  });

  test('remembers the choice and notifies listeners', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = await ThemeController.load();
    var notified = 0;
    controller.addListener(() => notified++);

    await controller.setMode(ThemeMode.dark);
    await controller.setMode(ThemeMode.dark);
    expect(notified, 1);

    final reloaded = await ThemeController.load();
    expect(reloaded.mode, ThemeMode.dark);
  });

  test('ignores an unknown saved value', () async {
    SharedPreferences.setMockInitialValues({ThemeController.prefsKey: 'sepia'});
    final controller = await ThemeController.load();
    expect(controller.mode, ThemeMode.system);
  });
}
