import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// `flutter test` runs this around every test file.
///
/// Flutter's default test window is 800×600, which is landscape, so every
/// screen would show its sideways layout (side rail, two columns). Tests
/// run upright instead, in a window as wide as the default and taller; the
/// sideways layout has its own tests in `test/app/landscape_test.dart`.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .implicitView!;
    view.devicePixelRatio = 3;
    view.physicalSize = const Size(800, 1000) * 3;
  });
  tearDown(() {
    final view =
        TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView!;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });
  await testMain();
}
