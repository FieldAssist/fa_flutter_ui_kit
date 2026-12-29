import 'dart:async';

import 'package:fa_flutter_ui_kit/fa_flutter_ui_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'CommonProgressDialog.doneAndHide: dialog closes → '
      'its success check unmounts without an assertion', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (c) {
        context = c;
        return const SizedBox();
      }),
    ));
    unawaited(CommonProgressDialog.show(context, customLoader: const Text('')));
    await tester.pump(const Duration(milliseconds: 200));

    final done = CommonProgressDialog.doneAndHide();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
    await done;

    expect(find.byType(Dialog), findsNothing);
    // Flare's success check asserted here on dispose (FD-1692).
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'CommonProgressDialog.hide: loader already popped and animating out → '
      'the page below stays', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: navigatorKey, home: const Text('home')),
    );
    final navigator = navigatorKey.currentState!;
    unawaited(
      navigator
          .push(MaterialPageRoute<void>(builder: (_) => const Text('page'))),
    );
    await tester.pumpAndSettle();
    unawaited(
      CommonProgressDialog.show(
        tester.element(find.text('page')),
        customLoader: const Text(''),
      ),
    );
    // Fully open, so that the pop below leaves it animating out.
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 200));
    navigator.pop();
    await tester.pump(const Duration(milliseconds: 50));

    await CommonProgressDialog.hide();
    await tester.pumpAndSettle();

    // Popping blindly here emptied GT's root stack (FD-3055).
    expect(find.text('page'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets(
      'CommonProgressDialog.hide: loader opened over an open one → '
      'both are closed', (tester) async {
    await tester.pumpWidget(const _App());
    final context = tester.element(find.text('page'));
    unawaited(CommonProgressDialog.show(context, customLoader: const Text('')));
    await tester.pumpFrames(const _App(), const Duration(milliseconds: 400));
    unawaited(CommonProgressDialog.show(context, customLoader: const Text('')));
    await tester.pumpFrames(const _App(), const Duration(milliseconds: 400));

    await CommonProgressDialog.hide();
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    expect(find.text('page'), findsOneWidget);
  });

  testWidgets(
      'CommonProgressDialog.hide: loader has not drawn a frame yet → '
      'it is closed', (tester) async {
    await tester.pumpWidget(const _App());
    final context = tester.element(find.text('page'));
    unawaited(CommonProgressDialog.show(context, customLoader: const Text('')));
    // Moves the clock on without a frame, as in a backgrounded app.
    await tester.binding.delayed(const Duration(milliseconds: 200));

    await CommonProgressDialog.hide();
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    expect(find.text('page'), findsOneWidget);
  });
}

class _App extends StatelessWidget {
  const _App();

  @override
  Widget build(BuildContext context) => const MaterialApp(home: Text('page'));
}
