// This file calls the legacy constructors with today's parameters, the
// deprecated ones included: that is what it checks.
// ignore_for_file: deprecated_member_use_from_same_package

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fa_flutter_api_client/fa_flutter_api_client.dart';
import 'package:fa_flutter_ui_kit/design.dart';
import 'package:fa_flutter_ui_kit/src/app/app_error_page.dart';
import 'package:fa_flutter_ui_kit/src/app/untrusted_device_widget.dart';
import 'package:fa_flutter_ui_kit/src/core/location_info/location_exception.dart';
import 'package:fa_flutter_ui_kit/src/modules/common/data_stream_builder/stream_error_widget.dart';
import 'package:fa_flutter_ui_kit/src/widgets/common/error/location_error.dart';
import 'package:fa_flutter_ui_kit/src/widgets/common/error/server_error.dart';
import 'package:fa_flutter_ui_kit/src/widgets/common/error/unknown_error.dart';
import 'package:fa_flutter_ui_kit/src/widgets/common/internet_not_available.dart';
import 'package:fa_flutter_ui_kit/src/widgets/common/no_internet_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

const _s = FaErrorStrings();

RequestOptions get _ro => RequestOptions();

Finder _screen(String name) =>
    find.bySemanticsIdentifier(FaErrorIds.screen(name));

/// Shows [page] on a second route, so the page's route can pop.
Future<void> _push(WidgetTester tester, Widget page) async {
  await tester.pumpWidget(gtLikeHost(const SizedBox()));
  unawaited(
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => page)),
  );
  await tester.pumpAndSettle();
}

class _FakeSpeaker implements FaSpeaker {
  final spoken = <String>[];

  @override
  Future<bool> canSpeak(String languageTag) async => true;

  @override
  Future<void> speak(String text, String languageTag) async => spoken.add(text);

  @override
  Future<void> stop() async {}
}

/// DMS's permission screen (fa_flutter_online_dms
/// `lib/modules/common/app_error_page.dart`), with one of its reasons.
Widget _dms(String reason) => UnknownErrorWidget(
      () {},
      pop: false,
      errorTitle: 'Permission required!',
      errorSubtitle: reason,
      errorImage: 'assets/images/sad.png',
      message: 'Please enable it from the settings.',
      padding: const EdgeInsets.symmetric(horizontal: 20),
      errorTitleStyle:
          const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
    );

/// The reason line's paragraph: the only Text whose data contains [part].
RenderParagraph _reasonParagraph(WidgetTester tester, String part) =>
    tester.renderObject<RenderParagraph>(find.byWidgetPredicate(
        (w) => w is Text && (w.data?.contains(part) ?? false)));

/// Whether characters [from]..[to] of [p]'s text are laid out, not cut by
/// the 2-line ellipsis.
bool _shown(RenderParagraph p, int from, int to) {
  final boxes =
      p.getBoxesForSelection(TextSelection(baseOffset: from, extentOffset: to));
  return boxes.isNotEmpty &&
      boxes.every((b) =>
          b.bottom <= p.size.height + 0.5 && b.right <= p.size.width + 0.5);
}

Future<void> _openDetails(WidgetTester tester) async {
  await tester.tap(find.bySemanticsIdentifier(FaErrorIds.link));
  await tester.pumpAndSettle();
  await tester.tap(find.text(_s.detailsForSupport));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadPoppins);
  setUp(FaRetryCountdown.debugResetCarryOver);

  group("today's constructors compile and show the new screen", () {
    for (final (name, screen, widget) in <(String, String, Widget)>[
      (
        'UnknownErrorWidget, every parameter',
        'page_did_not_open',
        Scaffold(
          body: UnknownErrorWidget(
            () {},
            message: 'x',
            pop: false,
            errorImage: 'a.png',
            errorTitle: 't',
            errorSubtitle: 's',
            showErrorImage: false,
            showErrorTitle: false,
            showErrorSubtitle: false,
            padding: EdgeInsets.zero,
            errorTitleStyle: const TextStyle(),
            errorSubtitleStyle: const TextStyle(),
            messageStyle: const TextStyle(),
          ),
        ),
      ),
      (
        'ServerErrorWidget',
        'system_down',
        Scaffold(body: ServerErrorWidget('boom', () {})),
      ),
      (
        'LocationErrorWidget in a Column, pop included',
        'location',
        Scaffold(
          body: Column(children: [
            LocationErrorWidget(
              error: 'Location is off',
              onRefreshTap: () {},
              hasSettingButton: true,
              pop: false,
            ),
          ]),
        ),
      ),
      (
        'InternetNotAvailable',
        'no_internet',
        Scaffold(body: InternetNotAvailable(() {})),
      ),
      ('NoInternetWidget', 'no_internet', NoInternetWidget(onRetry: () {})),
      (
        'UntrustedDeviceWidget',
        'phone_settings',
        const UntrustedDeviceWidget(
          isDeveloperMode: true,
          isAutoTimeZoneEnabled: true,
          isAutoTimeEnabled: true,
          isJailBroken: false,
          isRealDevice: true,
          isInstalledFromStore: true,
        ),
      ),
      (
        'AppErrorPage',
        'page_did_not_open',
        AppErrorPage('x', onRetryTap: () {}, hasSettingButton: true),
      ),
      (
        'StreamErrorWidget, debug parameters included',
        'page_did_not_open',
        Scaffold(
          body: StreamErrorWidget(
            'x',
            () {},
            userName: 'Ravi',
            userErpId: 'E42',
            currentTime: 'now',
            currentAppVersion: '9.1',
          ),
        ),
      ),
    ]) {
      testWidgets('$name → $screen', (tester) async {
        await tester.pumpWidget(gtLikeHost(widget));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(_screen(screen), findsOneWidget);
      });
    }
  });

  group('FaErrorView picks the screen', () {
    for (final (name, error, appStart, screen)
        in <(String, Object?, bool, String)>[
      ('String', 'x', false, 'page_did_not_open'),
      ('String at app start', 'x', true, 'app_did_not_open'),
      (
        'ServerError at app start',
        ServerError(requestOptions: _ro),
        true,
        'app_did_not_open'
      ),
      ('ServerError', ServerError(requestOptions: _ro), false, 'system_down'),
      (
        'ClientError',
        ClientError(requestOptions: _ro),
        false,
        'page_did_not_open'
      ),
      (
        'UnauthorizedError',
        UnauthorizedError(requestOptions: _ro),
        false,
        'no_access'
      ),
      (
        'NoInternetError',
        NoInternetError(requestOptions: _ro),
        false,
        'no_internet'
      ),
      (
        'UnstableInternetError',
        UnstableInternetError(requestOptions: _ro),
        false,
        'no_internet'
      ),
      ('LocationException', const LocationException('off'), true, 'location'),
    ]) {
      testWidgets('$name → $screen', (tester) async {
        await tester.pumpWidget(gtLikeHost(
          FaErrorView(error: error, appStart: appStart, onRetry: () {}),
        ));
        await tester.pump();
        expect(_screen(screen), findsOneWidget);
      });
    }

    testWidgets('a 403 body message replaces the reason line', (tester) async {
      await tester.pumpWidget(gtLikeHost(FaErrorView(
        error: UnauthorizedError(
          requestOptions: _ro,
          response: Response(
            requestOptions: _ro,
            statusCode: 403,
            data: {'message': 'Beat not assigned'},
          ),
        ),
      )));
      await tester.pump();
      expect(find.text('Beat not assigned'), findsOneWidget);
      expect(find.text(_s.noAccessReason), findsNothing);
    });

    testWidgets('legacyMessage replaces the reason line; blank is ignored',
        (tester) async {
      await tester.pumpWidget(gtLikeHost(
        const FaErrorView(error: null, legacyMessage: 'No factory data'),
      ));
      expect(find.text('No factory data'), findsOneWidget);
      await tester.pumpWidget(gtLikeHost(
        const FaErrorView(error: null, legacyMessage: '  '),
      ));
      expect(find.text(_s.pageDidNotOpenReason), findsOneWidget);
    });

    testWidgets('a new error gets a new screen State, the same one does not',
        (tester) async {
      State state() => tester.state(find.byType(FaPageDidNotOpenScreen));
      await tester.pumpWidget(gtLikeHost(const FaErrorView(error: 'a')));
      final first = state();
      // An equal String built again, as `snapshot.error.toString()` does.
      await tester.pumpWidget(
          gtLikeHost(FaErrorView(error: String.fromCharCodes('a'.codeUnits))));
      expect(state(), same(first));
      await tester.pumpWidget(gtLikeHost(const FaErrorView(error: 'b')));
      expect(state(), isNot(same(first)));
    });
  });

  group('StreamErrorWidget', () {
    testWidgets('ServerError → "Our system is down"', (tester) async {
      await tester.pumpWidget(gtLikeHost(Scaffold(
        body: StreamErrorWidget(ServerError(requestOptions: _ro), () {}),
      )));
      await tester.pump();
      expect(find.text(_s.systemDownTitle), findsOneWidget);
    });

    testWidgets('onTap → Try again calls it once; null → no Try again',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(gtLikeHost(
        Scaffold(body: StreamErrorWidget('x', () => taps++)),
      ));
      await tester.tap(find.text(_s.tryAgain));
      expect(taps, 1);
      await tester.pumpWidget(gtLikeHost(
        const Scaffold(body: StreamErrorWidget('y', null)),
      ));
      expect(find.text(_s.tryAgain), findsNothing);
    });

    testWidgets(
        'no host: userName, userErpId and currentAppVersion reach Details',
        (tester) async {
      await tester.pumpWidget(gtLikeHost(Scaffold(
        body: StreamErrorWidget('x', () {},
            userName: 'Ravi', userErpId: 'E42', currentAppVersion: '9.1'),
      )));
      await _openDetails(tester);
      // Exact lines: the time line can contain "9.1" (…:59.1…).
      for (final text in ['Ravi', 'E42', '9.1']) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('no host: the "--" defaults stay out of Details',
        (tester) async {
      await tester.pumpWidget(gtLikeHost(
        Scaffold(body: StreamErrorWidget('x', () {})),
      ));
      await _openDetails(tester);
      expect(find.text('x'), findsWidgets); // Details is open
      expect(find.textContaining('--'), findsNothing);
    });

    testWidgets("the host's own user wins over the parameters", (tester) async {
      await tester.pumpWidget(gtLikeHost(FaErrorHost(
        data: () => const FaErrorHostData(userName: 'Host user'),
        child: Scaffold(
          body: StreamErrorWidget('x', () {},
              userName: 'Param user', userErpId: 'E42'),
        ),
      )));
      await _openDetails(tester);
      expect(find.textContaining('Host user'), findsOneWidget);
      expect(find.textContaining('Param user'), findsNothing);
      expect(find.textContaining('E42'), findsOneWidget);
    });
  });

  group('AppErrorPage', () {
    testWidgets('isAppStart, String error → "App did not open"',
        (tester) async {
      await tester.pumpWidget(gtLikeHost(
        AppErrorPage('x', onRetryTap: () {}, isAppStart: true),
      ));
      await tester.pump();
      expect(find.text(_s.appDidNotOpenTitle), findsOneWidget);
    });

    testWidgets('default, String error → "This page did not open"',
        (tester) async {
      await tester.pumpWidget(gtLikeHost(AppErrorPage('x', onRetryTap: () {})));
      await tester.pump();
      expect(find.text(_s.pageDidNotOpenTitle), findsOneWidget);
      expect(find.text('x'), findsOneWidget);
    });

    testWidgets('under an RTL Directionality → screen is RTL', (tester) async {
      await tester.pumpWidget(const Directionality(
        textDirection: TextDirection.rtl,
        child: AppErrorPage('x'),
      ));
      await tester.pump();
      expect(
        Directionality.of(tester.element(find.byType(FaPageDidNotOpenScreen))),
        TextDirection.rtl,
      );
    });

    testWidgets('rebuilt with a new error → shows the new one', (tester) async {
      await tester.pumpWidget(gtLikeHost(const AppErrorPage('first')));
      await tester.pump();
      await tester.pumpWidget(gtLikeHost(const AppErrorPage('second')));
      await tester.pump();
      expect(find.text('second'), findsOneWidget);
      expect(find.text('first'), findsNothing);
    });

    testWidgets('no onRetryTap → no Try again', (tester) async {
      await tester.pumpWidget(gtLikeHost(const AppErrorPage('x')));
      await tester.pump();
      expect(find.text(_s.tryAgain), findsNothing);
    });

    testWidgets(
        'LocationException → location screen with its message as title; '
        'hasSettingButton shows Turn on location', (tester) async {
      await tester.pumpWidget(gtLikeHost(AppErrorPage(
        const LocationException('Please allow location'),
        onRetryTap: () {},
        hasSettingButton: true,
      )));
      await tester.pump();
      expect(find.text('Please allow location'), findsOneWidget);
      expect(find.text(_s.turnOnLocation), findsOneWidget);
    });
  });

  testWidgets(
      'UntrustedDeviceWidget under only a Directionality (no MaterialApp, as '
      'LifeCycleHelper mounts it) → Get help opens', (tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: UntrustedDeviceWidget(
        isDeveloperMode: false,
        isAutoTimeZoneEnabled: true,
        isAutoTimeEnabled: true,
        isJailBroken: true,
        isRealDevice: true,
      ),
    ));
    await tester.pump();
    await tester.tap(find.bySemanticsIdentifier(FaErrorIds.link));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(_s.detailsForSupport), findsOneWidget);
  });

  testWidgets(
      'UntrustedDeviceWidget with no MaterialApp, rebuilt with fresh flags '
      '(resume) → the step ticks', (tester) async {
    Widget mount({required bool developer}) => Directionality(
          textDirection: TextDirection.ltr,
          child: UntrustedDeviceWidget(
            isDeveloperMode: developer,
            isAutoTimeZoneEnabled: true,
            isAutoTimeEnabled: false,
            isJailBroken: false,
            isRealDevice: true,
          ),
        );
    await tester.pumpWidget(mount(developer: true));
    await tester.pump();
    expect(find.textContaining('0 of 2'), findsOneWidget);
    await tester.pumpWidget(mount(developer: false));
    await tester.pump();
    expect(find.textContaining('1 of 2'), findsOneWidget);
  });

  group('UnknownErrorWidget', () {
    testWidgets('pushed route: pop true → Go back; pop false → none',
        (tester) async {
      await _push(tester, Scaffold(body: UnknownErrorWidget(() {})));
      expect(find.text(_s.goBack), findsOneWidget);
      await _push(
          tester, Scaffold(body: UnknownErrorWidget(() {}, pop: false)));
      expect(find.text(_s.goBack), findsNothing);
    });

    testWidgets('message replaces the reason; blank message does not',
        (tester) async {
      await tester.pumpWidget(gtLikeHost(
        Scaffold(body: UnknownErrorWidget(() {}, message: 'No factory data')),
      ));
      expect(find.text('No factory data'), findsOneWidget);
      await tester.pumpWidget(gtLikeHost(
        Scaffold(body: UnknownErrorWidget(() {}, message: ' ')),
      ));
      expect(find.text(_s.pageDidNotOpenReason), findsOneWidget);
    });

    testWidgets(
        "DMS's permission call → its title, then the permission reason and "
        'the message in the reason line', (tester) async {
      const reason =
          'Please allow us to access camera for seamless app experience';
      await tester.pumpWidget(gtLikeHost(Scaffold(body: _dms(reason))));
      expect(find.text('Permission required!'), findsOneWidget);
      expect(find.text(_s.pageDidNotOpenTitle), findsNothing);
      expect(find.text('$reason. Please enable it from the settings.'),
          findsOneWidget);
    });

    testWidgets('a subtitle that ends a sentence is not given a second stop',
        (tester) async {
      await tester.pumpWidget(gtLikeHost(Scaffold(
        body: UnknownErrorWidget(() {},
            errorSubtitle: 'Location is off!', message: 'Turn it on.'),
      )));
      expect(find.text('Location is off! Turn it on.'), findsOneWidget);
    });

    testWidgets('custom subtitle, no message → the subtitle is the reason',
        (tester) async {
      await tester.pumpWidget(gtLikeHost(Scaffold(
        body: UnknownErrorWidget(() {}, errorSubtitle: 'Location'),
      )));
      expect(find.text('Location'), findsOneWidget);
    });

    testWidgets(
        'defaults, blank or old-default title and subtitle → no change: '
        '"This page did not open" and the old reason rules', (tester) async {
      for (final w in [
        UnknownErrorWidget(() {}, message: 'No factory data'),
        UnknownErrorWidget(() {},
            message: 'No factory data',
            errorTitle: 'Something is wrong.',
            errorSubtitle: 'Supercommander FA is fixing it'),
        UnknownErrorWidget(() {},
            message: 'No factory data', errorTitle: ' ', errorSubtitle: ''),
      ]) {
        await tester.pumpWidget(gtLikeHost(Scaffold(body: w)));
        expect(find.text(_s.pageDidNotOpenTitle), findsOneWidget);
        expect(find.text('No factory data'), findsOneWidget);
      }
      await tester
          .pumpWidget(gtLikeHost(Scaffold(body: UnknownErrorWidget(() {}))));
      expect(find.text(_s.pageDidNotOpenTitle), findsOneWidget);
      expect(find.text(_s.pageDidNotOpenReason), findsOneWidget);
    });

    testWidgets(
        'showErrorTitle / showErrorSubtitle false → the custom text is not '
        'shown', (tester) async {
      await tester.pumpWidget(gtLikeHost(Scaffold(
        body: UnknownErrorWidget(() {},
            errorTitle: 'Permission required!',
            errorSubtitle: 'Location',
            message: 'Please enable it from the settings.',
            showErrorTitle: false,
            showErrorSubtitle: false),
      )));
      expect(find.text(_s.pageDidNotOpenTitle), findsOneWidget);
      expect(find.text('Permission required!'), findsNothing);
      expect(find.text('Please enable it from the settings.'), findsOneWidget);
    });

    testWidgets('Listen reads the custom title', (tester) async {
      final speaker = _FakeSpeaker();
      await tester.pumpWidget(gtLikeHost(FaErrorHost(
        data: () => FaErrorHostData(speaker: speaker),
        child: Scaffold(body: _dms('Location')),
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsIdentifier(FaErrorIds.listen));
      await tester.pumpAndSettle();
      expect(
        speaker.spoken.single,
        startsWith(
            'Permission required!. Location. Please enable it from the settings.'),
      );
    });

    group('1.5× text on a 360×640 screen: the permission name stays visible',
        () {
      for (final (reason, name) in [
        ('Location', 'Location'),
        ('Please allow us to access storage to continue using app', 'storage'),
        (
          'Please allow us to access camera for seamless app experience',
          'camera'
        ),
        (
          'Please allow us to access microphone for seamless app experience',
          'microphone'
        ),
      ]) {
        testWidgets(name, (tester) async {
          tester.view
            ..physicalSize = const Size(360, 640)
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(gtLikeHost(
            Scaffold(body: _dms(reason)),
            textScale: 1.5,
          ));
          expect(tester.takeException(), isNull);
          final p = _reasonParagraph(tester, reason);
          final at = (p.text as TextSpan).toPlainText().indexOf(name);
          expect(_shown(p, at, at + name.length), isTrue,
              reason: '"$name" is cut');
        });
      }

      // The check above can fail: the end of DMS's longest reason line is cut.
      testWidgets('control: the cut tail is reported as not shown',
          (tester) async {
        tester.view
          ..physicalSize = const Size(360, 640)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        const reason =
            'Please allow us to access microphone for seamless app experience';
        await tester.pumpWidget(gtLikeHost(
          Scaffold(body: _dms(reason)),
          textScale: 1.5,
        ));
        final p = _reasonParagraph(tester, reason);
        final text = (p.text as TextSpan).toPlainText();
        expect(p.didExceedMaxLines, isTrue);
        expect(_shown(p, text.length - 9, text.length), isFalse);
      });
    });
  });
}
