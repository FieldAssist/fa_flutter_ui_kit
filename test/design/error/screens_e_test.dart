import 'package:fa_flutter_ui_kit/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

const _s = FaErrorStrings();

Widget _screen(FaErrorHostData data) => gtLikeHost(
      FaErrorHost(data: () => data, child: const FaLoginEndedScreen()),
    );

/// The `Semantics` widget carrying [id], offstage included.
Finder _byId(String id) => find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.identifier == id,
      skipOffstage: false,
    );

/// Scrolls the pinned action [id] into view, then taps it.
Future<void> _tapId(WidgetTester tester, String id) async {
  await tester.ensureVisible(_byId(id));
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsIdentifier(id));
  await tester.pumpAndSettle();
}

Finder _text(String text) => find.text(text, skipOffstage: false);

class _FakeSpeaker implements FaSpeaker {
  final spoken = <String>[];

  @override
  Future<bool> canSpeak(String languageTag) async => true;

  @override
  Future<void> speak(String text, String languageTag) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

void main() {
  setUpAll(loadPoppins);

  testWidgets(
      '03b: userName "Ravi Kumar", entries 3 → "Log in as Ravi", '
      '"3 entries are saved. They go after you log in."', (tester) async {
    await tester.pumpWidget(_screen(FaErrorHostData(
      userName: 'Ravi Kumar',
      userId: 'ID 20418',
      contextTitle: 'Gandhi Nagar beat',
      onLoginAgain: () {},
      unsentWork: () async => const FaUnsentWork(entries: 3),
    )));
    await tester.pumpAndSettle();

    expect(
      find.bySemanticsIdentifier(FaErrorIds.screen('login_ended')),
      findsOneWidget,
    );
    // Full page: the host's context block is shown.
    expect(_text('Gandhi Nagar beat'), findsOneWidget);
    expect(_text('Log in as Ravi'), findsOneWidget);
    expect(
      _text('3 entries are saved. They go after you log in.'),
      findsOneWidget,
    );
    expect(_text(_s.useSameLogin), findsOneWidget);
    expect(find.byType(FaAccountCard), findsOneWidget);
    expect(_text('Ravi Kumar'), findsOneWidget);
    expect(_text('ID 20418'), findsOneWidget);
  });

  testWidgets('03b: tap Log in as Ravi → onLoginAgain once', (tester) async {
    var logins = 0;
    await tester.pumpWidget(_screen(FaErrorHostData(
      userName: 'Ravi Kumar',
      onLoginAgain: () => logins++,
    )));
    await tester.pumpAndSettle();

    await _tapId(tester, FaErrorIds.primary);

    expect(logins, 1);
  });

  testWidgets('03b: nothing waiting → no saved notice, warning still shown',
      (tester) async {
    await tester.pumpWidget(_screen(FaErrorHostData(
      userName: 'Ravi Kumar',
      onLoginAgain: () {},
      unsentWork: () async => FaUnsentWork.none,
    )));
    await tester.pumpAndSettle();

    expect(find.textContaining('saved', skipOffstage: false), findsNothing);
    expect(_text(_s.doNotLoginAsOther), findsOneWidget);
  });

  testWidgets(
      '03b: otherWaiting only → "Your work is saved. It goes after you log in."',
      (tester) async {
    await tester.pumpWidget(_screen(FaErrorHostData(
      userName: 'Ravi Kumar',
      unsentWork: () async => const FaUnsentWork(otherWaiting: true),
    )));
    await tester.pumpAndSettle();

    expect(_text(_s.workSavedAfterLogin), findsOneWidget);
    expect(find.textContaining('entries are saved', skipOffstage: false),
        findsNothing);
  });

  // Review Focus 5: a throwing host callback hides only its own part.
  for (final (how, unsent) in <(String, Future<FaUnsentWork> Function())>[
    ('throws', () => throw StateError('db closed')),
    ('fails', () => Future<FaUnsentWork>.error(StateError('db closed'))),
  ]) {
    testWidgets(
        '03b: unsentWork $how → no saved notice, warning shown, no exception',
        (tester) async {
      await tester.pumpWidget(_screen(FaErrorHostData(
        userName: 'Ravi Kumar',
        onLoginAgain: () {},
        unsentWork: unsent,
      )));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('saved', skipOffstage: false), findsNothing);
      expect(_text(_s.doNotLoginAsOther), findsOneWidget);
      expect(_text('Log in as Ravi'), findsOneWidget);
    });
  }

  for (final name in [null, '   ']) {
    testWidgets(
        '03b: userName ${name == null ? 'null' : 'blank'} → "Log in", '
        'no account card', (tester) async {
      var logins = 0;
      await tester.pumpWidget(_screen(FaErrorHostData(
        userName: name,
        userId: 'ID 20418',
        onLoginAgain: () => logins++,
      )));
      await tester.pumpAndSettle();

      expect(_text(_s.logIn), findsOneWidget);
      expect(find.textContaining('{name}', skipOffstage: false), findsNothing);
      expect(
          find.textContaining('Log in as', skipOffstage: false), findsNothing);
      expect(find.byType(FaAccountCard, skipOffstage: false), findsNothing);
      expect(_text(_s.useSameLogin), findsNothing);
      expect(_text(_s.doNotLoginAsOther), findsOneWidget);

      await _tapId(tester, FaErrorIds.primary);
      expect(logins, 1);
    });
  }

  testWidgets('03b: userName "  Ravi   Kumar " → "Log in as Ravi"',
      (tester) async {
    await tester.pumpWidget(_screen(FaErrorHostData(
      userName: '  Ravi   Kumar ',
      onLoginAgain: () {},
    )));
    await tester.pumpAndSettle();

    expect(_text('Log in as Ravi'), findsOneWidget);
  });

  testWidgets(
      '03b: Get help opened twice → one support code, report has no error',
      (tester) async {
    final reports = <FaErrorReport>[];
    await tester.pumpWidget(_screen(FaErrorHostData(
      userName: 'Ravi Kumar',
      onLoginAgain: () {},
      createSupportCode: (r) async {
        reports.add(r);
        return '4821';
      },
    )));
    await tester.pumpAndSettle();

    await _tapId(tester, FaErrorIds.link);
    expect(find.text('4821'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await _tapId(tester, FaErrorIds.link);

    expect(find.text('4821'), findsOneWidget);
    expect(reports, hasLength(1));
    expect(reports.single.error, isNull);
    expect(reports.single.route, '/');
  });

  testWidgets(
      '03b: short height (compact) → "Use the same login" and the card stay',
      (tester) async {
    tester.view.physicalSize = const Size(640, 300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_screen(FaErrorHostData(
      userName: 'Ravi Kumar',
      onLoginAgain: () {},
    )));
    await tester.pumpAndSettle();

    expect(_text(_s.useSameLogin), findsOneWidget);
    expect(find.byType(FaAccountCard, skipOffstage: false), findsOneWidget);
  });

  testWidgets('03b: blank userId → the card shows no ID line', (tester) async {
    await tester.pumpWidget(_screen(FaErrorHostData(
      userName: 'Ravi Kumar',
      userId: '  ',
      onLoginAgain: () {},
    )));
    await tester.pumpAndSettle();

    // The initial and the name only.
    expect(
      find.descendant(
        of: find.byType(FaAccountCard, skipOffstage: false),
        matching: find.byType(Text, skipOffstage: false),
      ),
      findsNWidgets(2),
    );
  });

  testWidgets(
      '03b: Listen → reads title, reason, saved notice, warning, in order',
      (tester) async {
    final speaker = _FakeSpeaker();
    await tester.pumpWidget(_screen(FaErrorHostData(
      userName: 'Ravi Kumar',
      onLoginAgain: () {},
      unsentWork: () async => const FaUnsentWork(entries: 3),
      speaker: speaker,
    )));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsIdentifier(FaErrorIds.listen));
    await tester.pump();

    expect(speaker.spoken, [
      [
        _s.loginEndedTitle,
        _s.loginEndedReason,
        '3 entries are saved. They go after you log in.',
        _s.doNotLoginAsOther,
      ].join('. '),
    ]);
  });

  // Review Focus 1: long copy at GT's 1.5× cap on a small phone.
  testWidgets('03b: 360×640, text scale 1.5, long name → no overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var logins = 0;
    await tester.pumpWidget(gtLikeHost(
      textScale: 1.5,
      FaErrorHost(
        data: () => FaErrorHostData(
          userName: 'Venkataramanaswamy Subramaniam Ramachandran',
          userId: 'ID 2041820418',
          onLoginAgain: () => logins++,
          unsentWork: () async => const FaUnsentWork(entries: 1234),
        ),
        child: const FaLoginEndedScreen(),
      ),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await _tapId(tester, FaErrorIds.primary);
    expect(logins, 1);
  });

  testWidgets('03b: no host → renders, warning shown, no Log in button',
      (tester) async {
    await tester.pumpWidget(gtLikeHost(const FaLoginEndedScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(_text(_s.loginEndedTitle), findsOneWidget);
    expect(_text(_s.doNotLoginAsOther), findsOneWidget);
    expect(_byId(FaErrorIds.primary), findsNothing);
    expect(_byId(FaErrorIds.link), findsOneWidget);
  });
}
