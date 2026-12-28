import 'package:fa_flutter_ui_kit/src/constants/svgs.dart';
import 'package:fa_flutter_ui_kit/src/design/components/error/fa_error_state_v1.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

FaErrorState _state({
  List<FaErrorAction> actions = const [],
  FaErrorAction? help,
}) =>
    FaErrorState(
      illustration: Svgs.errorLocation,
      illustrationAspect: 1,
      badgeIcon: Icons.error_outline,
      title: 'Something failed',
      message: 'Why it matters',
      actions: actions,
      help: help,
    );

void main() {
  testWidgets('actions: first tapped → calls only its onTap', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(
      kitHost(
        Scaffold(
          body: _state(
            actions: [
              FaErrorAction('Fix', () => taps.add('fix')),
              FaErrorAction('Retry', () => taps.add('retry')),
            ],
          ),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Fix'));
    await tester.pump();
    await tester.tap(find.text('Fix'));
    await tester.pump();

    expect(taps, ['fix']);
  });

  testWidgets('help: link tapped → calls its onTap', (tester) async {
    var helped = 0;
    await tester.pumpWidget(
      kitHost(
        Scaffold(
          body: _state(help: FaErrorAction('Get help', () => helped++)),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Get help'));
    await tester.pump();
    await tester.tap(find.text('Get help'));
    await tester.pump();

    expect(helped, 1);
  });

  testWidgets('unbounded height: inside a list → lays out without errors',
      (tester) async {
    await tester.pumpWidget(
      kitHost(
        Scaffold(
          body: ListView(
            children: [
              _state(actions: [FaErrorAction('Retry', () {})]),
            ],
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Something failed'), findsOneWidget);
  });

  testWidgets(
      'wide, nearly full screen: text wraps in its 300px column '
      '→ scrolls instead of overflowing', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      kitHost(
        Scaffold(
          body: FaErrorState(
            illustration: Svgs.errorLocation,
            illustrationAspect: 1,
            badgeIcon: Icons.error_outline,
            title: 'A title long enough to wrap at three hundred pixels',
            message: 'And a message that is also long enough to wrap onto '
                'more lines inside the narrow text column.',
            actions: [
              FaErrorAction('Fix', () {}),
              FaErrorAction('Retry', () {}),
            ],
            help: FaErrorAction('Get help', () {}),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
