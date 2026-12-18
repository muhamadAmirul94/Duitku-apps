import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudgetly/core/money/money.dart';
import 'package:mybudgetly/core/region/country.dart';

/// Loads the app's real typeface before every test file, so widget tests lay
/// out text with the same metrics as a phone instead of the wide default test
/// font (which pushes widgets off-screen and hides real overflow problems).
/// Also resets the app-wide money format and country after every test.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final loader = FontLoader('PlusJakartaSans');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    final bytes = File('assets/fonts/PlusJakartaSans-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
  // The currency, number format and country are app-wide statics: never let one test's choice leak
  // into the next.
  tearDown(() {
    Money.reset();
    Region.reset();
  });
  await testMain();
}
