import 'dart:async';

import 'package:fa_flutter_ui_kit/ui_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends FaState<_Host> {
  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  Future<_HostState> pumpHost(WidgetTester tester) async {
    await tester.pumpWidget(const _Host());
    return tester.state<_HostState>(find.byType(_Host));
  }

  testWidgets(
    'asyncDebounce: called again while the first is running → runs once',
    (tester) async {
      final state = await pumpHost(tester);
      final firstDone = Completer<void>();
      var runs = 0;
      Future<void> action() {
        runs++;
        return firstDone.future;
      }

      unawaited(state.asyncDebounce(action));
      unawaited(state.asyncDebounce(action));
      firstDone.complete();
      await tester.pump();

      expect(runs, 1);
    },
  );

  testWidgets(
    'asyncDebounce: first call threw → the next one runs',
    (tester) async {
      final state = await pumpHost(tester);
      await expectLater(
        state.asyncDebounce(() async => throw StateError('failed')),
        throwsStateError,
      );
      var ran = false;

      await state.asyncDebounce(() async => ran = true);

      // a stuck flag would leave every debounced button on the page dead
      expect(ran, isTrue);
    },
  );

  testWidgets(
    'debounce: first call threw → runs again after the delay',
    (tester) async {
      final state = await pumpHost(tester);
      expect(
        () => state.debounce(() => throw StateError('failed')),
        throwsStateError,
      );
      await tester.pump(
        const Duration(milliseconds: FaState.kDebounceTimeInMilliseconds),
      );
      var ran = false;

      state.debounce(() => ran = true);
      await tester.pump(
        const Duration(milliseconds: FaState.kDebounceTimeInMilliseconds),
      );

      expect(ran, isTrue);
    },
  );
}
