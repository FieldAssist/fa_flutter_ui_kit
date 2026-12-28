import 'package:fa_flutter_ui_kit/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

const _style = TextStyle();
const _bold = TextStyle(fontWeight: FontWeight.bold);

String _same(String s) => s;

/// [l] stretches the chain and tile labels, for the large-text run.
List<Widget> _allBlocks([String Function(String) l = _same]) => [
      const FaErrorNotice(
          kind: FaNoticeKind.success, text: 'Saved', title: 'Done'),
      const FaErrorNotice(kind: FaNoticeKind.warning, text: 'Do not uninstall'),
      FaConnectionChain(nodes: [
        FaChainNode(
            l('Phone'), l('Working'), FaNodeState.ok, Icons.phone_android),
        FaChainNode(l('Internet'), l('No connection'), FaNodeState.failed,
            Icons.wifi_off),
        FaChainNode(l('Server'), l('Waiting'), FaNodeState.waiting, Icons.dns),
      ]),
      FaStepList(current: 1, steps: [
        const FaStep(text: 'Open **Settings**', done: true),
        FaStep(
            text: 'Turn on **Location**',
            demo: const FaToggleDemo(label: 'Location', state: 'On', on: true)),
        const FaStep(text: 'Return'),
      ]),
      FaQuickTilesDemo(mobileData: l('Mobile data'), wifi: l('Wi-Fi')),
      const FaPageLoadingVisual(),
      const FaAccountCard(name: 'Ravi Kumar', id: 'EMP-1'),
    ];

void main() {
  test('faBoldSpans: middle bold', () {
    final s = faBoldSpans('Turn on **Location Services** now', _style, _bold)
        .cast<TextSpan>();
    expect(s.map((e) => e.text), ['Turn on ', 'Location Services', ' now']);
    expect(s[1].style, _bold);
    expect(s[0].style, _style);
  });

  test('faBoldSpans: unmatched marker stays literal', () {
    final s = faBoldSpans('a **b', _style, _bold).cast<TextSpan>();
    expect(s.length, 1);
    expect(s.single.text, 'a **b');
  });

  test('faBoldSpans: only bold', () {
    final s = faBoldSpans('**x**', _style, _bold).cast<TextSpan>();
    expect(s.length, 1);
    expect(s.single.style, _bold);
  });

  testWidgets('FaConnectionChain order and labels', (t) async {
    await t.pumpWidget(gtLikeHost(Scaffold(body: _allBlocks()[2])));
    for (final s in [
      'Phone',
      'Working',
      'Internet',
      'No connection',
      'Server',
      'Waiting'
    ]) {
      expect(find.text(s), findsOneWidget);
    }
    expect(
        t.getCenter(find.text('Phone')).dx <
            t.getCenter(find.text('Internet')).dx,
        isTrue);
    expect(
        t.getCenter(find.text('Internet')).dx <
            t.getCenter(find.text('Server')).dx,
        isTrue);
  });

  testWidgets('FaConnectionChain RTL: first node rightmost', (t) async {
    await t.pumpWidget(gtLikeHost(Scaffold(body: _allBlocks()[2]),
        direction: TextDirection.rtl));
    expect(
        t.getCenter(find.text('Phone')).dx >
            t.getCenter(find.text('Server')).dx,
        isTrue);
  });

  testWidgets('FaStepList: demo only for current; done shows check', (t) async {
    await t.pumpWidget(gtLikeHost(Scaffold(
        body: FaStepList(current: 0, steps: [
      const FaStep(text: 'one', demo: Text('DEMO0')),
      const FaStep(text: 'two', demo: Text('DEMO1')),
    ]))));
    expect(find.text('DEMO0'), findsOneWidget);
    expect(find.text('DEMO1'), findsNothing);

    await t.pumpWidget(gtLikeHost(Scaffold(
        body: FaStepList(current: 1, steps: const [
      FaStep(text: 'one', done: true),
      FaStep(text: 'two'),
    ]))));
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('FaAccountCard shows initial and name', (t) async {
    await t.pumpWidget(
        gtLikeHost(const Scaffold(body: FaAccountCard(name: 'Ravi Kumar'))));
    expect(find.text('R'), findsOneWidget);
    expect(find.text('Ravi Kumar'), findsOneWidget);
  });

  for (final (scale, l) in [(1.0, _same), (1.5, (String s) => '$s $s $s')]) {
    testWidgets('blocks lay out inside bounded FaErrorState, textScale $scale',
        (t) async {
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final b = _allBlocks(l);
      await t.pumpWidget(gtLikeHost(
        FaErrorState(
          screenId: 'x',
          tone: FaErrorTone.brand,
          title: 'T',
          visual: Column(children: b.sublist(2)),
          notices: b.sublist(0, 2),
        ),
        textScale: scale,
      ));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('blocks lay out in unbounded height', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
        gtLikeHost(Scaffold(body: ListView(children: _allBlocks()))));
    expect(t.takeException(), isNull);
  });

  // Real Poppins metrics: the test font has no line gap and narrower words.
  group('at GT\'s 1.5× text cap', () {
    setUpAll(loadPoppins);

    Future<void> pump(WidgetTester t, Widget child) async {
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(gtLikeHost(Scaffold(body: child), textScale: 1.5));
    }

    int lines(WidgetTester t, String text) => t
        .renderObject<RenderParagraph>(find.text(text))
        .getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: text.length))
        .map((b) => b.top)
        .toSet()
        .length;

    testWidgets('FaConnectionChain: no word breaks mid-way', (t) async {
      await pump(
        t,
        const FaConnectionChain(nodes: [
          FaChainNode('Your phone', 'OK', FaNodeState.ok, Icons.phone_android),
          FaChainNode('Internet', 'OK', FaNodeState.ok, Icons.language),
          FaChainNode('FieldAssist', 'Not working', FaNodeState.failed,
              Icons.cloud_outlined),
        ]),
      );

      expect(lines(t, 'Internet'), 1);
      expect(lines(t, 'FieldAssist'), 1);
      expect(t.takeException(), isNull);
    });

    testWidgets('FaStepList: the step number has room inside its circle',
        (t) async {
      await pump(
        t,
        const FaStepList(current: 0, steps: [FaStep(text: 'Open settings')]),
      );

      final circle = t.getSize(find
          .ancestor(of: find.text('1'), matching: find.byType(DecoratedBox))
          .first);
      expect(t.getSize(find.text('1')).height,
          lessThanOrEqualTo(circle.height - 4));
    });
  });
}
