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
}
