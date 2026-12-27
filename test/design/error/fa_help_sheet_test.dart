import 'package:dio/dio.dart';
import 'package:fa_flutter_ui_kit/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

final _report = FaErrorReport(error: 'boom', time: DateTime(2026, 1, 2));

/// An error like the api client's `ClientError` with no response.
class _BrokenError {
  @override
  String toString() => throw StateError('response is null');
}

Widget _trigger(Future<String?> code, {FaErrorReport? report}) => Builder(
      builder: (c) => TextButton(
        onPressed: () =>
            FaHelpSheet.show(c, report: report ?? _report, code: code),
        child: const Text('open'),
      ),
    );

FaErrorHostData _data({
  String? manager = '999',
  List<String>? calls,
}) =>
    FaErrorHostData(
      supportPhone: '011-411-70666',
      whatsAppSupportNumber: '9111',
      managerPhone: manager,
      userName: 'Ravi',
      onCall: (n) => calls?.add(n),
      onWhatsApp: (_) {},
    );

Future<void> _open(WidgetTester t, Widget home) async {
  await t.pumpWidget(home);
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('FaHelpSheet: code resolves "4821" → shows 4821', (t) async {
    await _open(
        t,
        gtLikeHost(
            FaErrorHost(data: _data, child: _trigger(Future.value('4821')))));
    expect(find.text('4821'), findsOneWidget);
  });

  testWidgets('FaHelpSheet: code null → no code box, Call support still shown',
      (t) async {
    await _open(
        t,
        gtLikeHost(
            FaErrorHost(data: _data, child: _trigger(Future.value(null)))));
    expect(find.text('4821'), findsNothing);
    expect(find.text(const FaErrorStrings().tellThemThisNumber), findsNothing);
    expect(find.text(const FaErrorStrings().callSupport), findsOneWidget);
  });

  testWidgets('FaHelpSheet: no managerPhone → no Call my manager', (t) async {
    await _open(
        t,
        gtLikeHost(FaErrorHost(
            data: () => _data(manager: null),
            child: _trigger(Future.value(null)))));
    expect(find.text(const FaErrorStrings().callMyManager), findsNothing);
  });

  testWidgets('FaHelpSheet: tap Call support → onCall("011-411-70666") once',
      (t) async {
    final calls = <String>[];
    await _open(
        t,
        gtLikeHost(FaErrorHost(
            data: () => _data(calls: calls),
            child: _trigger(Future.value(null)))));
    await t.tap(find.text(const FaErrorStrings().callSupport));
    await t.pumpAndSettle();
    expect(calls, ['011-411-70666']);
    expect(find.text(const FaErrorStrings().helpTitle), findsOneWidget);
  });

  testWidgets(
      'FaHelpSheet: host wraps only the screen (inside home:) → sheet still shows Call support',
      (t) async {
    await _open(
        t,
        MaterialApp(
            home:
                FaErrorHost(data: _data, child: _trigger(Future.value(null)))));
    expect(find.text(const FaErrorStrings().callSupport), findsOneWidget);
  });

  testWidgets('FaHelpSheet: details list the report and user', (t) async {
    await _open(
        t,
        gtLikeHost(
            FaErrorHost(data: _data, child: _trigger(Future.value(null)))));
    await t.tap(find.text(const FaErrorStrings().detailsForSupport));
    await t.pumpAndSettle();
    expect(find.text('boom'), findsOneWidget);
    expect(find.text('Ravi'), findsOneWidget);
    expect(find.text(_report.time.toIso8601String()), findsOneWidget);
  });

  testWidgets(
      'FaHelpSheet: report message differs from the error line → details '
      'list both; same → listed once', (t) async {
    Future<void> details(String message) async {
      await _open(
          t,
          gtLikeHost(FaErrorHost(
              data: _data,
              child: _trigger(Future.value(null),
                  report: FaErrorReport(
                      error: 'boom',
                      message: message,
                      time: DateTime(2026, 1, 2))))));
      await t.tap(find.text(const FaErrorStrings().detailsForSupport));
      await t.pumpAndSettle();
    }

    await details('Your shops did not open. Try again.');
    expect(find.text('boom'), findsOneWidget);
    expect(find.text('Your shops did not open. Try again.'), findsOneWidget);

    await t.pumpWidget(const SizedBox());
    await details('boom');
    expect(find.text('boom'), findsOneWidget);
  });

  testWidgets(
      'FaHelpSheet: error whose toString throws → details show its type, '
      'no exception', (t) async {
    await _open(
        t,
        gtLikeHost(FaErrorHost(
            data: _data,
            child: _trigger(Future.value(null),
                report: FaErrorReport(
                    error: _BrokenError(), time: DateTime(2026, 1, 2))))));
    await t.tap(find.text(const FaErrorStrings().detailsForSupport));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('_BrokenError'), findsOneWidget);
  });

  test('faSupportCode: createSupportCode throws → null', () async {
    final host = FaErrorHostData(createSupportCode: (_) async => throw 'x');
    expect(await faSupportCode(host, _report), isNull);
    expect(await faSupportCode(const FaErrorHostData(), _report), isNull);
  });

  testWidgets('FaHelpSheet: failed request → Details shows its path, no query',
      (t) async {
    final report = FaErrorReport(
      error: DioException(
        requestOptions: RequestOptions(
          baseUrl: 'https://api.example.com/',
          path: 'check/login?user=a&password=secret',
        ),
      ),
      time: DateTime(2026, 1, 2),
    );
    await _open(
        t,
        gtLikeHost(FaErrorHost(
            data: _data, child: _trigger(Future.value(null), report: report))));
    await t.tap(find.text(const FaErrorStrings().detailsForSupport));
    await t.pumpAndSettle();

    expect(find.textContaining('/check/login'), findsOneWidget);
    expect(find.textContaining('secret'), findsNothing);
  });
}
