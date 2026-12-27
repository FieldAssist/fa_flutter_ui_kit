import 'dart:async';

import 'package:fa_flutter_ui_kit/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

class _FakeSpeaker implements FaSpeaker {
  _FakeSpeaker({this.finishes = false});

  /// False: `speak` never completes, like a voice still reading.
  final bool finishes;
  final spoken = <String>[];
  var stops = 0;

  @override
  Future<bool> canSpeak(String languageTag) async => true;

  @override
  Future<void> speak(String text, String languageTag) {
    spoken.add(text);
    return finishes ? Future.value() : Completer<void>().future;
  }

  @override
  Future<void> stop() async => stops++;
}

const _visual = Key('visual');

FaErrorState _frame({
  FaErrorPlacement placement = FaErrorPlacement.embedded,
  String? contextTitle,
  String? contextSubtitle,
  String? reason,
}) =>
    FaErrorState(
      screenId: 'page_did_not_open',
      tone: FaErrorTone.brand,
      title: 'Your shops did not open',
      reason: reason,
      visual: const SizedBox(key: _visual, height: 80),
      primary: FaErrorAction('Try again', () {}),
      placement: placement,
      contextTitle: contextTitle,
      contextSubtitle: contextSubtitle,
      speech: const ['App did not open', 'Load again'],
    );

/// The `Semantics` widget carrying [id], offstage included. Unlike
/// `find.bySemanticsIdentifier` it finds one past the viewport's cache
/// extent, which has no semantics node until it is scrolled near.
Finder _byId(String id) => find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.identifier == id,
      skipOffstage: false,
    );

/// Shows [page] on a second route, so `Navigator.canPop` is true.
Future<void> _push(
  WidgetTester tester,
  Widget page, {
  TextDirection direction = TextDirection.ltr,
}) async {
  await tester.pumpWidget(gtLikeHost(const SizedBox(), direction: direction));
  unawaited(
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => page)),
  );
  await tester.pumpAndSettle();
}

Widget _spoken(_FakeSpeaker speaker) => gtLikeHost(
      FaErrorHost(
        data: () => FaErrorHostData(speaker: speaker),
        child: _frame(),
      ),
    );

void main() {
  // Real file reads hang inside testWidgets' fake async zone.
  setUpAll(loadPoppins);

  testWidgets('FaErrorState: embedded → no back arrow and no context block',
      (tester) async {
    await _push(
      tester,
      _frame(
        contextTitle: "Today's shops",
        contextSubtitle: 'Gandhi Nagar beat',
      ),
    );

    expect(find.text('Your shops did not open'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
    expect(find.text('Gandhi Nagar beat'), findsNothing);
  });

  testWidgets(
      'FaErrorState: fullPage on a pushed route → back arrow and context shown',
      (tester) async {
    await _push(
      tester,
      FaErrorHost(
        data: () => const FaErrorHostData(contextSubtitle: 'Gandhi Nagar beat'),
        child: _frame(
          placement: FaErrorPlacement.fullPage,
          contextTitle: "Today's shops",
        ),
      ),
    );

    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    expect(find.text("Today's shops"), findsOneWidget);
    expect(find.text('Gandhi Nagar beat'), findsOneWidget);
    expect(
      find.bySemanticsIdentifier(FaErrorIds.screen('page_did_not_open')),
      findsOneWidget,
    );

    await tester.tap(find.bySemanticsIdentifier(FaErrorIds.back));
    await tester.pumpAndSettle();

    expect(find.byType(FaErrorState), findsNothing);
  });

  testWidgets(
      'FaErrorState: onBack given → back arrow calls it, the route stays',
      (tester) async {
    var backs = 0;
    await _push(
      tester,
      FaErrorState(
        screenId: 'page_did_not_open',
        tone: FaErrorTone.brand,
        title: 'Your shops did not open',
        placement: FaErrorPlacement.fullPage,
        onBack: () => backs++,
      ),
    );

    await tester.tap(find.bySemanticsIdentifier(FaErrorIds.back));
    await tester.pumpAndSettle();

    expect(backs, 1);
    expect(find.byType(FaErrorState), findsOneWidget);
  });

  testWidgets('FaErrorState: fullPage at the app root → no back arrow',
      (tester) async {
    await tester.pumpWidget(
      gtLikeHost(_frame(placement: FaErrorPlacement.fullPage)),
    );

    expect(find.byIcon(Icons.arrow_back), findsNothing);
  });

  testWidgets(
      'FaErrorState: fullPage at the app root, rebuilt under an open sheet → '
      'still no back arrow', (tester) async {
    late StateSetter rebuild;
    late BuildContext pageContext;
    await tester.pumpWidget(
      gtLikeHost(StatefulBuilder(builder: (context, setState) {
        rebuild = setState;
        pageContext = context;
        return _frame(placement: FaErrorPlacement.fullPage);
      })),
    );
    unawaited(showModalBottomSheet<void>(
      context: pageContext,
      builder: (_) => const SizedBox(height: 100),
    ));
    await tester.pumpAndSettle();
    rebuild(() {});
    await tester.pump();

    expect(find.byIcon(Icons.arrow_back), findsNothing);
  });

  testWidgets(
      'FaErrorState: unbounded height inside ListView → lays out without '
      'exceptions', (tester) async {
    await tester.pumpWidget(
      gtLikeHost(
        Scaffold(
          body: ListView(
            children: [_frame(placement: FaErrorPlacement.fullPage)],
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Your shops did not open'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byKey(_visual), findsNothing);
  });

  testWidgets(
      'FaErrorState: 360x640, textScale 1.5, triple-length strings → no '
      'overflow, primary reachable by scrolling', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    String x3(String s) => '$s $s $s';
    var taps = 0;

    await tester.pumpWidget(
      gtLikeHost(
        FaErrorHost(
          data: () => FaErrorHostData(
            contextTitle: x3('Good morning, Ravi'),
            contextSubtitle: x3('Day not started yet'),
            speaker: _FakeSpeaker(),
          ),
          child: FaErrorState(
            screenId: 'app_did_not_open',
            tone: FaErrorTone.warning,
            placement: FaErrorPlacement.fullPage,
            title: x3('App did not open'),
            reason: x3("Today's shops and products did not load fully."),
            visual: const SizedBox(key: _visual, height: 160),
            notices: [
              Text(x3('Stand where the signal is good, then tap below.')),
            ],
            primary: FaErrorAction(
              x3('Load again'),
              () => taps++,
              icon: Icons.refresh_rounded,
            ),
            secondary: FaErrorAction(x3('Go back'), () {}),
            link: FaErrorAction(
              x3('Get help'),
              () {},
              icon: Icons.call_outlined,
            ),
            speech: const ['App did not open'],
          ),
        ),
        textScale: 1.5,
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Listen'), findsOneWidget);

    await tester.ensureVisible(_byId(FaErrorIds.primary));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier(FaErrorIds.primary));
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets(
      'FaErrorState: 360x640, textScale 1.5, visual built by a LayoutBuilder '
      '→ no exception, primary reachable by scrolling', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var taps = 0;

    await tester.pumpWidget(
      gtLikeHost(
        FaErrorState(
          screenId: 'page_did_not_open',
          tone: FaErrorTone.brand,
          placement: FaErrorPlacement.fullPage,
          title: 'Your shops did not open',
          reason: 'Try again. It mostly works.',
          visual: LayoutBuilder(
            builder: (_, constraints) =>
                SizedBox(width: constraints.maxWidth, height: 400),
          ),
          notices: const [Text('Your saved orders are safe.')],
          primary: FaErrorAction('Try again', () => taps++),
          secondary: FaErrorAction('Go back', () {}),
          link: FaErrorAction('Get help', () {}),
        ),
        textScale: 1.5,
      ),
    );

    expect(tester.takeException(), isNull);

    await tester.ensureVisible(_byId(FaErrorIds.primary));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsIdentifier(FaErrorIds.primary));
    await tester.pump();

    expect(taps, 1);
  });

  testWidgets('FaErrorState: no speaker in host → no Listen pill',
      (tester) async {
    await tester.pumpWidget(gtLikeHost(_frame()));
    await tester.pump();

    expect(find.text('Listen'), findsNothing);
    expect(find.bySemanticsIdentifier(FaErrorIds.listen), findsNothing);
  });

  testWidgets(
      'FaErrorState: speaker that canSpeak → tap speaks the joined speech once',
      (tester) async {
    final speaker = _FakeSpeaker();
    await tester.pumpWidget(_spoken(speaker));
    await tester.pump();

    await tester.tap(find.bySemanticsIdentifier(FaErrorIds.listen));
    await tester.pump();

    expect(speaker.spoken, ['App did not open. Load again']);
    expect(find.text('Stop'), findsOneWidget);

    await tester.tap(find.bySemanticsIdentifier(FaErrorIds.listen));
    await tester.pump();

    expect(speaker.spoken, hasLength(1));
    expect(speaker.stops, 1);
    expect(find.text('Listen'), findsOneWidget);
  });

  testWidgets('FaErrorState: removed while speaking → stop called',
      (tester) async {
    final speaker = _FakeSpeaker();
    await tester.pumpWidget(_spoken(speaker));
    await tester.pump();
    await tester.tap(find.text('Listen'));
    await tester.pump();

    await tester.pumpWidget(const SizedBox());

    expect(speaker.stops, 1);
  });

  testWidgets(
      'FaErrorState: reading ends on its own → pill back to Listen, no stop '
      'on dispose', (tester) async {
    final speaker = _FakeSpeaker(finishes: true);
    await tester.pumpWidget(_spoken(speaker));
    await tester.pump();
    await tester.tap(find.text('Listen'));
    await tester.pump();

    expect(speaker.spoken, hasLength(1));
    expect(find.text('Listen'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());

    expect(speaker.stops, 0);
  });

  testWidgets(
      'FaErrorState: filled button under company gradient → its DecoratedBox '
      'uses that gradient', (tester) async {
    const company =
        LinearGradient(colors: [Color(0xFFEE6C35), Color(0xFFD84315)]);
    await tester.pumpWidget(gtLikeHost(_frame(), gradient: company));

    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.bySemanticsIdentifier(FaErrorIds.primary),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );

    expect((box.decoration as BoxDecoration).gradient, company);
  });

  testWidgets(
      'FaErrorState: reason longer than three lines → maxLines 3 with ellipsis',
      (tester) async {
    final reason = List.filled(20, 'Try again. It mostly works.').join(' ');
    await tester.pumpWidget(gtLikeHost(_frame(reason: reason)));

    final text = tester.widget<Text>(find.text(reason));

    expect(text.maxLines, 3);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(
      tester.renderObject<RenderParagraph>(find.text(reason)).didExceedMaxLines,
      isTrue,
    );
  });

  testWidgets(
      'FaErrorState: RTL fullPage on a pushed route → back arrow at the start '
      '(right) edge, no exception', (tester) async {
    await _push(
      tester,
      _frame(placement: FaErrorPlacement.fullPage),
      direction: TextDirection.rtl,
    );

    expect(tester.takeException(), isNull);
    final back = find.bySemanticsIdentifier(FaErrorIds.back);
    final title = find.text('Your shops did not open');
    expect(tester.getTopRight(back).dx, tester.getTopRight(title).dx);
    expect(
      tester.getCenter(back).dx,
      greaterThan(tester.getCenter(title).dx),
    );
  });

  testWidgets(
      'FaErrorState: bounded height 200 → compact (no visual), scrolls, no '
      'exception', (tester) async {
    await tester.pumpWidget(
      gtLikeHost(
        Center(
          child: SizedBox(
            height: 200,
            child: FaErrorState(
              screenId: 'page_did_not_open',
              tone: FaErrorTone.brand,
              title: 'Your shops did not open',
              reason: 'Try again. It mostly works.',
              visual: const SizedBox(key: _visual, height: 80),
              primary: FaErrorAction('Try again', () {}),
              secondary: FaErrorAction('Go back', () {}),
              link: FaErrorAction('Get help', () {}),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byKey(_visual), findsNothing);
    final scrollable = find.descendant(
      of: find.byType(FaErrorState),
      matching: find.byType(Scrollable),
    );
    final position = tester.state<ScrollableState>(scrollable).position;
    expect(position.maxScrollExtent, greaterThan(0));

    await tester.drag(scrollable, const Offset(0, -100));
    await tester.pump();

    expect(position.pixels, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  for (final (name, primary, ink) in [
    ('dark primary', const Color(0xFF072A72), Colors.white),
    ('light primary', const Color(0xFFFFE082), null),
  ]) {
    testWidgets(
        'FaErrorState: warning tone, $name → primary band, readable text and '
        'status bar icons', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: FaTheme.extensions(seed: primary)),
          home: const FaErrorState(
            screenId: 'no_internet',
            tone: FaErrorTone.warning,
            placement: FaErrorPlacement.fullPage,
            title: 'No internet here',
            reason: 'Step outside or go near the road.',
          ),
        ),
      );
      final look = FaErrorLook.of(tester.element(find.byType(FaErrorState)));
      final band = tester.widget<Material>(
        find
            .ancestor(
              of: find.text('No internet here'),
              matching: find.byType(Material),
            )
            .first,
      );
      Color? textColor(String text) =>
          tester.widget<Text>(find.text(text)).style?.color;
      final expected = ink ?? look.textPrimary;

      expect(band.color, primary);
      expect(textColor('No internet here'), expected);
      expect(textColor('Step outside or go near the road.'), expected);
      expect(
        tester
            .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
              find.descendant(
                of: find.byType(FaErrorState),
                matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
              ),
            )
            .value
            .statusBarIconBrightness,
        ink == null ? Brightness.dark : Brightness.light,
      );
    });
  }

  testWidgets('FaNoAccessScreen: full page → shows the locked page picture',
      (tester) async {
    await tester.pumpWidget(gtLikeHost(
      const FaNoAccessScreen(
        error: null,
        placement: FaErrorPlacement.fullPage,
      ),
    ));

    expect(
      find.descendant(
        of: find.byType(FaPageLoadingVisual),
        matching: find.byIcon(Icons.lock_outline_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('FaAppDidNotOpenScreen: full page → shows the stuck phone',
      (tester) async {
    await tester.pumpWidget(gtLikeHost(
      const FaAppDidNotOpenScreen(
        error: null,
        placement: FaErrorPlacement.fullPage,
      ),
    ));

    expect(find.byType(FaAppStuckVisual), findsOneWidget);
  });

  testWidgets(
      'FaErrorState: dark band page closed → next page gets dark status bar '
      'icons back', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      gtLikeHost(
        const FaErrorState(
          screenId: 'no_internet',
          tone: FaErrorTone.warning,
          placement: FaErrorPlacement.fullPage,
          title: 'No internet here',
        ),
      ),
    );
    expect(
      SystemChrome.latestStyle?.statusBarIconBrightness,
      Brightness.light,
    );

    await tester.pumpWidget(gtLikeHost(const SizedBox()));
    await tester.pump();

    expect(SystemChrome.latestStyle?.statusBarIconBrightness, Brightness.dark);
  });

  testWidgets(
      'FaErrorState: fullPage under a 24 dp status bar → band starts at the '
      'top, its content below the status bar', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 24);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      gtLikeHost(_frame(placement: FaErrorPlacement.fullPage)),
    );
    final title = find.text('Your shops did not open');
    final band =
        find.ancestor(of: title, matching: find.byType(Material)).first;

    expect(tester.getTopLeft(band).dy, 0);
    expect(tester.getTopLeft(title).dy, greaterThanOrEqualTo(24 + 12));
  });

  testWidgets(
      'FaErrorState: fullPage under a 24 dp status bar → a band-tinted strip '
      'stays pinned behind the status bar', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 24);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      gtLikeHost(_frame(placement: FaErrorPlacement.fullPage)),
    );
    final look = FaErrorLook.of(tester.element(find.byType(FaErrorState)));
    final strip = find.byWidgetPredicate(
      (w) => w is ColoredBox && w.color == look.headerTint(FaErrorTone.brand),
    );

    expect(tester.getRect(strip).top, 0);
    expect(tester.getRect(strip).height, 24);
  });

  testWidgets(
      'FaErrorState: 1024 wide → header, body and actions share one 480 '
      'column', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(gtLikeHost(_frame()));
    const side = (1024 - 480) / 2;

    expect(tester.getTopLeft(find.text('Your shops did not open')).dx, side);
    expect(tester.getTopLeft(find.byKey(_visual)).dx, side);
    expect(tester.getTopLeft(find.bySemanticsIdentifier(FaErrorIds.primary)).dx,
        side);
    expect(
      tester.getTopRight(find.bySemanticsIdentifier(FaErrorIds.primary)).dx,
      1024 - side,
    );
  });

  testWidgets(
      'FaErrorState: fullPage with Listen and back → tap targets at least 48 '
      'dp', (tester) async {
    await _push(
      tester,
      FaErrorHost(
        data: () => FaErrorHostData(speaker: _FakeSpeaker()),
        child: _frame(placement: FaErrorPlacement.fullPage),
      ),
    );
    await tester.pump();

    expect(find.bySemanticsIdentifier(FaErrorIds.listen), findsOneWidget);
    expect(tester.getSize(find.bySemanticsIdentifier(FaErrorIds.back)),
        const Size(48, 48));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });

  for (final (details, matcher) in [
    (const [('Company', 'Acme (12)'), ('Version', '7.4.0')], findsOneWidget),
    (const <(String, String)>[], findsNothing),
  ]) {
    testWidgets(
        'account details: host gives ${details.length} → card shown accordingly',
        (tester) async {
      await tester.pumpWidget(gtLikeHost(FaErrorHost(
        data: () => FaErrorHostData(accountDetails: details),
        child: _frame(),
      )));

      expect(_byId(FaErrorIds.accountDetails), matcher);
      for (final (label, value) in details) {
        expect(find.text(label), findsOneWidget);
        expect(find.text(value), findsOneWidget);
      }
    });
  }

  testWidgets('account details: host data changes on rebuild → first kept',
      (tester) async {
    var reads = 0;
    Widget page() => gtLikeHost(FaErrorHost(
          data: () => FaErrorHostData(accountDetails: [('Time', '${++reads}')]),
          child: _frame(),
        ));
    await tester.pumpWidget(page());
    final shown = reads;

    await tester.pumpWidget(page());

    // the time the error appeared, not the time of the last rebuild
    expect(find.text('1'), findsOneWidget);
    expect(reads, greaterThan(shown));
  });
}
