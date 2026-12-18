import 'package:fa_flutter_ui_kit/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void main() {
  setUp(FaRetryCountdown.debugResetCarryOver);

  test(
      'FaRetrySchedule: nextDouble 0.5 -> 15,30,60,120,120,120,120 s then null',
      () {
    final s = FaRetrySchedule(nextDouble: () => 0.5);
    final waits = [
      for (Duration? d = s.next(); d != null; d = s.next()) d.inSeconds
    ];
    expect(waits, [15, 30, 60, 120, 120, 120, 120]);
    expect(s.next(), isNull);
  });

  test('FaRetrySchedule: nextDouble 0.0 -> first wait 12 s', () {
    expect(FaRetrySchedule(nextDouble: () => 0.0).next(),
        const Duration(seconds: 12));
  });

  test('FaRetrySchedule: nextDouble 1.0 -> total of all waits <= 600 s', () {
    final s = FaRetrySchedule(nextDouble: () => 1.0);
    var total = Duration.zero;
    for (Duration? d = s.next(); d != null; d = s.next()) {
      total += d;
    }
    expect(total, lessThanOrEqualTo(const Duration(seconds: 600)));
    expect(total, greaterThan(Duration.zero));
  });

  Widget host(FaRetryCountdown c) => gtLikeHost(Scaffold(body: c));

  testWidgets(
      'FaRetryCountdown: after 15 s onRetry called once, text restarts at 30',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(host(FaRetryCountdown(
      onRetry: () => calls++,
      template: 'Trying again in {s} seconds',
      schedule: FaRetrySchedule(nextDouble: () => 0.5),
    )));
    expect(find.text('Trying again in 15 seconds'), findsOneWidget);
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(calls, 1);
    expect(find.text('Trying again in 30 seconds'), findsOneWidget);
  });

  testWidgets(
      'FaRetryCountdown: removed at 10 s, pump 30 s -> never retries, no exception',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(host(FaRetryCountdown(
      onRetry: () => calls++,
      template: 'Trying again in {s} seconds',
      schedule: FaRetrySchedule(nextDouble: () => 0.5),
    )));
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
    expect(calls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'FaRetryCountdown: no schedule, disposed mid-wait and rebuilt within '
      '2 min → restarts that wait in full, not a fresh schedule',
      (tester) async {
    Widget countdown() =>
        host(FaRetryCountdown(onRetry: () {}, template: '{s}'));
    int shown() => int.parse(tester.widget<Text>(find.byType(Text)).data!);
    // 15 s already used, so this schedule draws 30 s: a fresh one (12..18)
    // and a further next() (60) both read differently.
    FaRetryCountdown.debugResetCarryOver(
        FaRetrySchedule(nextDouble: () => 0.5)..next());

    await tester.pumpWidget(countdown());
    expect(shown(), 30);
    await tester.pump(const Duration(seconds: 5));
    expect(shown(), 25);

    // GT's flow page: the loader replaces the error UI, then it fails again.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(countdown());

    expect(shown(), 30);
  });

  testWidgets(
      'FaRetryCountdown: no schedule, rebuilt after each retry → reads 15, '
      'then 30, then 60', (tester) async {
    FaRetryCountdown.debugResetCarryOver(
        FaRetrySchedule(nextDouble: () => 0.5));
    final shown = <String>[];

    for (var cycle = 0; cycle < 3; cycle++) {
      var retried = false;
      await tester.pumpWidget(host(FaRetryCountdown(
        onRetry: () => retried = true,
        template: '{s}',
      )));
      shown.add(tester.widget<Text>(find.byType(Text)).data!);
      for (var s = 0; !retried && s < 200; s++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(retried, isTrue);
      // The loader replaces the error UI; the next failure builds anew.
      await tester.pumpWidget(const SizedBox());
    }

    expect(shown, ['15', '30', '60']);
  });

  testWidgets(
      'FaRetryCountdown: schedule spent after one wait → retries once, then '
      'renders nothing and never ticks again', (tester) async {
    final schedule = FaRetrySchedule(nextDouble: () => 0.5);
    for (var i = 0; i < 6; i++) {
      schedule.next(); // 15+30+60+120+120+120 s: one 120 s wait is left.
    }
    var calls = 0;
    await tester.pumpWidget(host(FaRetryCountdown(
      onRetry: () => calls++,
      template: '{s}',
      schedule: schedule,
    )));
    expect(find.text('120'), findsOneWidget);

    await tester.pump(const Duration(seconds: 120));
    expect(calls, 1);
    expect(find.byIcon(Icons.sync), findsNothing);

    // A live timer would keep calling onRetry.
    await tester.pump(const Duration(minutes: 10));
    expect(calls, 1);
    expect(find.byIcon(Icons.sync), findsNothing);
  });
}
