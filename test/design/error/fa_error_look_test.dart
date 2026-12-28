import 'package:fa_flutter_ui_kit/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

Future<FaErrorLook> _look(WidgetTester tester, Widget host) async {
  late FaErrorLook look;
  await tester.pumpWidget(host);
  look = FaErrorLook.of(tester.element(find.byType(SizedBox).first));
  return look;
}

void main() {
  const navy = Color(0xFF072A72);
  const company = LinearGradient(colors: [Color(0xFFEE6C35), navy]);

  test(
      'FaGradients.fromSeed: no primaryAction → companyAction null, primaryAction is the MT sweep',
      () {
    final g = FaGradients.fromSeed(navy);

    expect(g.companyAction, isNull);
    expect(g.primaryAction.colors.length, 3);
  });

  test(
      'FaGradients.fromSeed: company gradient → companyAction and primaryAction are it',
      () {
    final g = FaGradients.fromSeed(navy, primaryAction: company);

    expect(g.companyAction, company);
    expect(g.primaryAction, company);
  });

  testWidgets('FaErrorLook: company gradient → filledFill is that gradient',
      (tester) async {
    final look =
        await _look(tester, gtLikeHost(const SizedBox(), gradient: company));

    expect((look.filledFill as BoxDecoration).gradient, company);
  });

  testWidgets('FaErrorLook: no gradient → filledFill is solid accent',
      (tester) async {
    final look = await _look(tester, gtLikeHost(const SizedBox()));
    final fill = look.filledFill as BoxDecoration;

    expect(fill.color, navy);
    expect(fill.gradient, isNull);
  });

  testWidgets(
      'FaErrorLook: host without FaTheme extensions → accent is colorScheme.primary',
      (tester) async {
    const orange = Color(0xFFD84315);
    final look = await _look(
      tester,
      MaterialApp(
        theme: ThemeData(colorScheme: const ColorScheme.light(primary: orange)),
        home: const SizedBox(),
      ),
    );

    expect(look.accent, orange);
  });

  testWidgets('FaErrorLook: text styles carry no fontFamily', (tester) async {
    final look = await _look(tester, gtLikeHost(const SizedBox()));

    for (final s in [
      look.contextTitle,
      look.contextSubtitle,
      look.title,
      look.reason,
      look.body,
      look.bodyStrong,
      look.button,
      look.link,
      look.bigCode,
    ]) {
      expect(s.fontFamily, isNull);
    }
  });
}
