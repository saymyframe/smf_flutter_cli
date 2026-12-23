import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{app_name}}/core/app/reduced_motion.dart';

/// Whether the content of the widget is asked for less motion on a device
/// with [features], which it gets while the widget is shown.
Future<bool> _asksWith(
  WidgetTester tester,
  FakeAccessibilityFeatures features,
) async {
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    const ReducedMotion(child: SizedBox(key: ValueKey('content'))),
  );
  tester.platformDispatcher.accessibilityFeaturesTestValue = features;
  await tester.pump();
  return MediaQuery.disableAnimationsOf(
    tester.element(find.byKey(const ValueKey('content'))),
  );
}

void main() {
  testWidgets('asks for less motion with Reduce Motion of iOS on', (
    tester,
  ) async {
    const on = FakeAccessibilityFeatures(reduceMotion: true);
    expect(await _asksWith(tester, on), isTrue);
    // And no longer once the user turns it off.
    const off = FakeAccessibilityFeatures();
    expect(await _asksWith(tester, off), isFalse);
  });

  testWidgets('asks for less motion with "Remove animations" of Android on', (
    tester,
  ) async {
    const on = FakeAccessibilityFeatures(disableAnimations: true);
    expect(await _asksWith(tester, on), isTrue);
  });

  testWidgets('leaves the rest of the MediaQuery as it is', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _asksWith(tester, const FakeAccessibilityFeatures(boldText: true));

    final content = tester.element(find.byKey(const ValueKey('content')));
    expect(MediaQuery.boldTextOf(content), isTrue);
    expect(MediaQuery.textScalerOf(content).scale(10), 20);
  });
}
