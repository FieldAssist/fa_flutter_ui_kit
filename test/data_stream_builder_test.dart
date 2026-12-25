import 'dart:async';

import 'package:fa_flutter_ui_kit/design.dart' show FaErrorStrings;
import 'package:fa_flutter_ui_kit/fa_flutter_ui_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'DataStreamBuilder renders StreamErrorWidget when onErrorRefresh is null and an error occurs',
      (WidgetTester tester) async {
    final controller = StreamController<String>();
    addTearDown(controller.close);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DataStreamBuilder<String>(
          stream: controller.stream,
          onData: (data) => Text(data),
          // onErrorRefresh is intentionally omitted (null)
          // onError is also omitted (null)
        ),
      ),
    ));

    // Emit error
    controller.addError('Something went wrong');

    // This should not crash anymore
    await tester.pump();

    // Check if error widget is shown
    expect(find.byType(StreamErrorWidget), findsOneWidget);
    expect(find.text('Something went wrong'), findsOneWidget);
    // No retry callback → no Try again (error screens v2, spec §5.2).
    expect(find.text(const FaErrorStrings().tryAgain), findsNothing);
  });

  testWidgets(
      'DataStreamBuilder renders Retry button when onErrorRefresh is provided',
      (WidgetTester tester) async {
    final controller = StreamController<String>();
    addTearDown(controller.close);
    bool refreshCalled = false;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DataStreamBuilder<String>(
          stream: controller.stream,
          onData: (data) => Text(data),
          onErrorRefresh: () {
            refreshCalled = true;
          },
        ),
      ),
    ));

    // Emit error
    controller.addError('Something went wrong');
    await tester.pump();

    // Check if error widget is shown
    expect(find.byType(StreamErrorWidget), findsOneWidget);
    expect(find.text('Something went wrong'), findsOneWidget);

    // Find and tap the Retry button: "Try again" on the page-did-not-open
    // screen that StreamErrorWidget now shows for a String error.
    final retryButton = find.text(const FaErrorStrings().tryAgain);
    expect(retryButton, findsOneWidget);

    await tester.tap(retryButton);
    await tester.pump();

    expect(refreshCalled, isTrue);
  });
}
