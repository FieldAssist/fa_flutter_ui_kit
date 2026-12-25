import 'package:fa_flutter_ui_kit/design.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'FaErrorHost.of: no host above → default data with English strings',
      (t) async {
    late FaErrorHostData d;
    await t.pumpWidget(Builder(builder: (c) {
      d = FaErrorHost.of(c);
      return const SizedBox();
    }));
    expect(d.strings.getHelp, 'Get help');
    expect(d.unsentWork, isNull);
    expect(d.worksOffline, isFalse);
  });

  testWidgets('FaErrorHost.of: reads the data function on every call',
      (t) async {
    var name = 'Ravi';
    late BuildContext ctx;
    await t.pumpWidget(FaErrorHost(
      data: () => FaErrorHostData(userName: name),
      child: Builder(builder: (c) {
        ctx = c;
        return const SizedBox();
      }),
    ));
    expect(FaErrorHost.of(ctx).userName, 'Ravi');
    name = 'Asha';
    expect(FaErrorHost.of(ctx).userName, 'Asha');
  });

  testWidgets('FaErrorHost.of: data throws → error reported, default data',
      (t) async {
    late FaErrorHostData d;
    await t.pumpWidget(FaErrorHost(
      data: () => throw StateError('host broke'),
      child: Builder(builder: (c) {
        d = FaErrorHost.of(c);
        return const SizedBox();
      }),
    ));
    expect(t.takeException(), isStateError);
    expect(d.strings.getHelp, 'Get help');
  });

  testWidgets('nested host overrides context via copyWith, keeps the rest',
      (t) async {
    late BuildContext ctx;
    await t.pumpWidget(FaErrorHost(
      data: () => const FaErrorHostData(userName: 'Ravi', worksOffline: true),
      child: Builder(builder: (outer) {
        return FaErrorHost(
          data: () => FaErrorHost.of(outer)
              .copyWith(contextTitle: 'Orders', contextSubtitle: 'Today'),
          child: Builder(builder: (c) {
            ctx = c;
            return const SizedBox();
          }),
        );
      }),
    ));
    final d = FaErrorHost.of(ctx);
    expect(d.contextTitle, 'Orders');
    expect(d.contextSubtitle, 'Today');
    expect(d.userName, 'Ravi');
    expect(d.worksOffline, isTrue);
  });

  test('FaUnsentWork.anything: entries 0 and otherWaiting true → true', () {
    expect(const FaUnsentWork(otherWaiting: true).anything, isTrue);
    expect(FaUnsentWork.none.anything, isFalse);
    expect(const FaUnsentWork(entries: 2).anything, isTrue);
  });

  test('FaErrorStrings defaults are verbatim', () {
    const s = FaErrorStrings();
    expect(s.speechLanguage, 'en');
    expect(s.appDidNotOpenReason,
        "Today's shops and products did not load fully.");
    expect(s.mobileDataHint, 'Tap the button, then tap "Mobile data"');
    expect(s.locationTip1,
        'Turn on **Location Services** in your device settings and set accuracy to **High/Precise**.');
    expect(s.locationTip3,
        'Test by opening **Google Maps** - if it shows your location, **restart this app**.');
    expect(s.logInAs, 'Log in as {name}');
    expect(s.logIn, 'Log in');
  });
}
