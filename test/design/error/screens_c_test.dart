import 'dart:async';

import 'package:fa_flutter_ui_kit/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

const _channel = MethodChannel('com.spencerccf.app_settings/methods');

class _Speaker implements FaSpeaker {
  final spoken = <String>[];

  @override
  Future<bool> canSpeak(String languageTag) async => true;

  @override
  Future<void> speak(String text, String languageTag) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

/// "uninstall" in any case, offstage included.
final _uninstall = find.textContaining(
  RegExp('uninstall', caseSensitive: false),
  findRichText: true,
  skipOffstage: false,
);

/// The `Semantics` widget carrying [id], offstage included.
Finder _byId(String id) => find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.identifier == id,
      skipOffstage: false,
    );

Future<void> _tap(WidgetTester tester, String id) async {
  await tester.ensureVisible(_byId(id));
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsIdentifier(id));
  await tester.pumpAndSettle();
}

FaPhoneSettingsScreen _screen({
  bool developer = false,
  bool autoTimeZone = true,
  bool autoTime = true,
  bool rooted = false,
  bool real = true,
  bool fromStore = true,
}) =>
    FaPhoneSettingsScreen(
      isDeveloperMode: developer,
      isAutoTimeZoneEnabled: autoTimeZone,
      isAutoTimeEnabled: autoTime,
      isJailBroken: rooted,
      isRealDevice: real,
      isInstalledFromStore: fromStore,
    );

/// Copy as long as GT's Tamil or Bengali.
const _long = FaErrorStrings(
  phoneSettingsTitle: 'உங்கள் தொலைபேசியில் {n} அமைப்புகளைச் சரிசெய்யவும்',
  phoneSettingsReason:
      'அதன் பிறகு உங்கள் நாள் தொடங்கலாம். இது சில நிமிடங்கள் மட்டுமே ஆகும்.',
  stepDeveloperOptions:
      'அமைப்புகளில் **டெவலப்பர் விருப்பங்களை** முடக்கி, பிறகு இந்தப் பயன்பாட்டுக்குத் திரும்பவும்',
  demoDeveloperOptions: 'டெவலப்பர் விருப்பங்கள் மற்றும் பிழைத்திருத்தம்',
  demoOnMakeOff: 'இயக்கத்தில் உள்ளது. இதை முடக்கவும்.',
  openDeveloperOptions: 'டெவலப்பர் விருப்பங்களைத் திறக்கவும்',
  cannotFindIt: 'கண்டுபிடிக்க முடியவில்லையா? உதவி பெறவும்',
);

Widget _hosted(Widget screen, FaErrorHostData data) =>
    gtLikeHost(FaErrorHost(data: () => data, child: screen));

void main() {
  setUpAll(loadPoppins);

  late List<MethodCall> settingsCalls;
  setUp(() {
    settingsCalls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
      settingsCalls.add(call);
      return null;
    });
  });
  tearDown(() => TestDefaultBinaryMessengerBinding
      .instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_channel, null));

  testWidgets(
      '07: developer mode + auto time off → title "Fix 2 phone settings", '
      '"0 of 2 done"', (tester) async {
    await tester
        .pumpWidget(gtLikeHost(_screen(developer: true, autoTime: false)));
    await tester.pumpAndSettle();

    expect(find.bySemanticsIdentifier(FaErrorIds.screen('phone_settings')),
        findsOneWidget);
    expect(find.text('Fix 2 phone settings'), findsOneWidget);
    expect(find.text('0 of 2 done'), findsOneWidget);
    expect(find.text('Turn off Developer options'), findsOneWidget);
    expect(find.text('Turn on automatic time'), findsOneWidget);
    expect(find.text('Turn on automatic time zone'), findsNothing);
    expect(find.text('On. Make it off.'), findsOneWidget); // current demo
    expect(find.bySemanticsIdentifier(FaErrorIds.back), findsNothing);
    expect(find.text('Open developer options'), findsOneWidget);
    expect(find.text('Cannot find it? Get help'), findsOneWidget);
    expect(find.byIcon(Icons.call_outlined), findsOneWidget);

    await _tap(tester, FaErrorIds.primary);
    expect(settingsCalls.single.method, 'openSettings');
    expect(settingsCalls.single.arguments,
        {'asAnotherTask': true, 'type': 'developer'});
  });

  testWidgets(
      '07: rebuilt with developer mode false → step 1 ticked, "1 of 2 done", '
      'primary is Open date & time settings', (tester) async {
    final developer = ValueNotifier(true);
    addTearDown(developer.dispose);
    await tester.pumpWidget(gtLikeHost(ValueListenableBuilder<bool>(
      valueListenable: developer,
      builder: (_, on, __) => _screen(developer: on, autoTime: false),
    )));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsNothing);

    developer.value = false;
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.text('Fix 2 phone settings'), findsOneWidget);
    expect(find.text('1 of 2 done'), findsOneWidget);
    expect(find.text('Off. Make it on.'), findsOneWidget);
    expect(find.text('Open developer options'), findsNothing);
    expect(find.text('Open date & time settings'), findsOneWidget);

    await _tap(tester, FaErrorIds.primary);
    expect(settingsCalls.single.arguments,
        {'asAnotherTask': true, 'type': 'date'});
  });

  testWidgets('07: a check that starts failing after first build is listed too',
      (tester) async {
    final autoTime = ValueNotifier(true);
    addTearDown(autoTime.dispose);
    await tester.pumpWidget(gtLikeHost(ValueListenableBuilder<bool>(
      valueListenable: autoTime,
      builder: (_, on, __) => _screen(developer: on, autoTime: on),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Fix 1 phone setting'), findsOneWidget);

    // Back from Settings: developer options off, but automatic time off too.
    autoTime.value = false;
    await tester.pumpAndSettle();

    expect(find.text('Fix 2 phone settings'), findsOneWidget);
    expect(find.text('1 of 2 done'), findsOneWidget);
    expect(find.text('Turn on automatic time'), findsOneWidget);
    expect(find.text('Open date & time settings'), findsOneWidget);
  });

  testWidgets('07: Listen reads title, reason and every step not done',
      (tester) async {
    final speaker = _Speaker();
    await tester.pumpWidget(_hosted(
      _screen(developer: true, autoTime: false),
      FaErrorHostData(speaker: speaker),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsIdentifier(FaErrorIds.listen));
    await tester.pumpAndSettle();

    // The frame joins the parts with '. '.
    expect(
      speaker.spoken.single,
      allOf(
        startsWith('Fix 2 phone settings. Then your day can start.'),
        endsWith('. Turn off Developer options. Turn on automatic time'),
      ),
    );
  });

  testWidgets(
      '07: not from store, unsentWork not answered yet → Get help, no Install',
      (tester) async {
    final answer = Completer<FaUnsentWork>();
    await tester.pumpWidget(_hosted(
      _screen(fromStore: false),
      FaErrorHostData(
        unsentWork: () => answer.future,
        onOpenStore: () => fail('store opened before unsentWork answered'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Install from Play Store'), findsNothing);
    await _tap(tester, FaErrorIds.primary);
    expect(find.bySemanticsIdentifier(FaErrorIds.details), findsOneWidget);
  });

  testWidgets(
      '07: left while unsentWork is pending → no setState after dispose',
      (tester) async {
    final answer = Completer<FaUnsentWork>();
    await tester.pumpWidget(_hosted(
      _screen(fromStore: false),
      FaErrorHostData(unsentWork: () => answer.future),
    ));
    await tester.pumpWidget(const SizedBox());

    answer.complete(FaUnsentWork.none);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('07: not from store, nothing waiting, no store opener → Get help',
      (tester) async {
    await tester.pumpWidget(_hosted(
      _screen(fromStore: false),
      FaErrorHostData(unsentWork: () async => FaUnsentWork.none),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Install from Play Store'), findsNothing);
    await _tap(tester, FaErrorIds.primary);
    expect(find.bySemanticsIdentifier(FaErrorIds.details), findsOneWidget);
  });

  testWidgets(
      '07: not from store, unsentWork entries 2 → "2 entries are still '
      'waiting. Get help before reinstalling." and no Install action',
      (tester) async {
    await tester.pumpWidget(_hosted(
      _screen(fromStore: false),
      FaErrorHostData(
        unsentWork: () async => const FaUnsentWork(entries: 2),
        onOpenStore: () => fail('store opened while work is waiting'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(
        find.text('2 entries are still waiting. Get help before reinstalling.'),
        findsOneWidget);
    expect(find.text('Install from Play Store'), findsNothing);

    await _tap(tester, FaErrorIds.primary);
    expect(find.bySemanticsIdentifier(FaErrorIds.details), findsOneWidget);
  });

  testWidgets('07: not from store, only other work waiting → storeLockedWork',
      (tester) async {
    await tester.pumpWidget(_hosted(
      _screen(fromStore: false),
      FaErrorHostData(
        unsentWork: () async => const FaUnsentWork(otherWaiting: true),
        onOpenStore: () {},
      ),
    ));
    await tester.pumpAndSettle();

    expect(
        find.text(
            'Some of your work is still waiting. Get help before reinstalling.'),
        findsOneWidget);
    expect(find.text('Install from Play Store'), findsNothing);
  });

  testWidgets(
      '07: not from store, nothing waiting → Install from Play Store calls '
      'onOpenStore once', (tester) async {
    var opened = 0;
    await tester.pumpWidget(_hosted(
      _screen(fromStore: false),
      FaErrorHostData(
        unsentWork: () async => FaUnsentWork.none,
        onOpenStore: () => opened++,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Install the app from Play Store'), findsOneWidget);
    expect(find.text('Install from Play Store'), findsOneWidget);
    await _tap(tester, FaErrorIds.primary);
    expect(opened, 1);
  });

  testWidgets(
      '07: unsentWork throws or its future fails → no Install, Get help shown',
      (tester) async {
    final throwing = <Future<FaUnsentWork> Function()>[
      () => throw StateError('db closed'),
      () async => throw StateError('db closed'),
    ];
    for (final unsentWork in throwing) {
      await tester.pumpWidget(_hosted(
        _screen(fromStore: false),
        FaErrorHostData(
          unsentWork: unsentWork,
          onOpenStore: () => fail('store opened with unsent work unknown'),
        ),
      ));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Install the app from Play Store'), findsOneWidget);
      expect(find.text('Install from Play Store'), findsNothing);
      await _tap(tester, FaErrorIds.primary);
      expect(find.bySemanticsIdentifier(FaErrorIds.details), findsOneWidget);
      // A fresh state per case, so unsentWork is read again.
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('07: rooted and emulator → steps have only Get help',
      (tester) async {
    await tester.pumpWidget(gtLikeHost(_screen(rooted: true, real: false)));
    await tester.pumpAndSettle();

    expect(find.text('Fix 2 phone settings'), findsOneWidget);
    expect(find.text('This phone is rooted. It cannot be fixed here.'),
        findsOneWidget);
    expect(find.text('This is not a real phone. Use your work phone.'),
        findsOneWidget);
    await _tap(tester, FaErrorIds.primary);
    expect(find.bySemanticsIdentifier(FaErrorIds.details), findsOneWidget);
    expect(settingsCalls, isEmpty);
  });

  testWidgets(
      '07: every step failing, long copy, 360×640 at 1.5× fits, LTR and RTL',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(gtLikeHost(
        FaErrorHost(
          data: () => FaErrorHostData(strings: _long),
          child: _screen(
            developer: true,
            autoTimeZone: false,
            autoTime: false,
            rooted: true,
            real: false,
            fromStore: false,
          ),
        ),
        direction: direction,
        textScale: 1.5,
      ));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await _tap(tester, FaErrorIds.primary);
      expect(settingsCalls.last.arguments,
          {'asAnotherTask': true, 'type': 'developer'});
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('07: never shows the word "uninstall"', (tester) async {
    for (final work in [const FaUnsentWork(entries: 3), FaUnsentWork.none]) {
      await tester.pumpWidget(_hosted(
        _screen(
          developer: true,
          autoTimeZone: false,
          autoTime: false,
          rooted: true,
          real: false,
          fromStore: false,
        ),
        FaErrorHostData(unsentWork: () async => work, onOpenStore: () {}),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Fix 6 phone settings'), findsOneWidget);
      expect(_uninstall, findsNothing);
      // A fresh state per case, so unsentWork is read again.
      await tester.pumpWidget(const SizedBox());
    }
  });
}
