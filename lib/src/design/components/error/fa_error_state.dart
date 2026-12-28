import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemChrome, SystemUiOverlayStyle;

import 'blocks/fa_error_details_card.dart';
import 'fa_error_buttons.dart';
import 'fa_error_host.dart';
import 'fa_error_ids.dart';
import 'fa_error_look.dart';

/// Where an [FaErrorState] sits.
enum FaErrorPlacement {
  /// The whole page: back arrow (when the route can pop) and context block.
  fullPage,

  /// Inside a host page with its own app bar: neither.
  embedded,
}

/// One labelled action on an error screen.
@immutable
class FaErrorAction {
  const FaErrorAction(this.label, this.onTap, {this.icon, this.id});

  final String label;
  final FutureOr<void> Function() onTap;
  final IconData? icon;

  /// The `Semantics` identifier; null uses the slot's [FaErrorIds] value.
  final String? id;
}

/// The frame every error screen is built on: a tinted header band (back
/// arrow, context block, Listen pill, title, reason), a body (visual, then
/// notices) and actions pinned at the bottom.
///
/// In an unbounded or short (< 360) height it collapses to a compact block:
/// header, notices and actions inline, with no visual, back arrow or context.
class FaErrorState extends StatefulWidget {
  const FaErrorState({
    required this.screenId,
    required this.tone,
    required this.title,
    this.reason,
    this.visual,
    this.notices = const [],
    this.primary,
    this.secondary,
    this.link,
    this.placement = FaErrorPlacement.embedded,
    this.contextTitle,
    this.contextSubtitle,
    this.speech = const [],
    this.onBack,
    super.key,
  });

  /// Names the screen in its `Semantics` identifier, [FaErrorIds.screen].
  final String screenId;
  final FaErrorTone tone;
  final String title;

  /// At most three lines, then an ellipsis.
  final String? reason;
  final Widget? visual;
  final List<Widget> notices;

  /// Filled.
  final FaErrorAction? primary;

  /// Outlined.
  final FaErrorAction? secondary;

  /// A text link with an icon, usually "Get help".
  final FaErrorAction? link;
  final FaErrorPlacement placement;

  /// Override the host's context block (full page only).
  final String? contextTitle;
  final String? contextSubtitle;

  /// What Listen reads, in order.
  final List<String> speech;

  /// What the back arrow does; null pops the route. The arrow shows only
  /// when the route can pop.
  final VoidCallback? onBack;

  @override
  State<FaErrorState> createState() => _FaErrorStateState();
}

class _FaErrorStateState extends State<FaErrorState> {
  static const double _contentMaxWidth = 480;
  static const double _compactBelow = 360;
  static const double _pad = 16;

  FaSpeaker? _speaker;
  late String _lang;

  /// Read once: they may carry the time the error appeared.
  late final List<(String, String)> _accountDetails;
  bool _canSpeak = false;
  bool _speaking = false;

  /// Whether this screen turned the status bar icons white.
  bool _whiteStatusIcons = false;

  /// Bumped per speak and stop, so a stale reading's end is ignored.
  int _utterance = 0;

  @override
  void initState() {
    super.initState();
    final host = FaErrorHost.of(context);
    final speaker = _speaker = host.speaker;
    _lang = host.strings.speechLanguage;
    _accountDetails = host.accountDetails;
    if (speaker != null && widget.speech.isNotEmpty) {
      Future.sync(() => speaker.canSpeak(_lang)).then<void>(
        (ok) {
          if (ok && mounted) {
            setState(() => _canSpeak = true);
          }
        },
        onError: (Object _) {},
      );
    }
  }

  @override
  void dispose() {
    if (_speaking) {
      _quiet(_speaker!.stop);
    }
    if (_whiteStatusIcons) {
      // A next page with no style of its own would keep the white icons.
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarBrightness: Brightness.light,
          statusBarIconBrightness: Brightness.dark,
        ),
      );
      // This runs after the frame that showed the next page, so one more
      // frame lets a page with its own style (a dark app bar) set it again.
      WidgetsBinding.instance.scheduleFrame();
    }
    super.dispose();
  }

  /// Runs a speaker call, ignoring its errors.
  static void _quiet(Future<void> Function() call) =>
      unawaited(Future.sync(call).catchError((Object _) {}));

  void _toggleListen() {
    final speaker = _speaker!;
    if (_speaking) {
      _utterance++;
      _quiet(speaker.stop);
      setState(() => _speaking = false);
    } else {
      final utterance = ++_utterance;
      setState(() => _speaking = true);
      unawaited(
        Future.sync(() => speaker.speak(widget.speech.join('. '), _lang))
            .catchError((Object _) {})
            .whenComplete(() {
          if (mounted && utterance == _utterance) {
            setState(() => _speaking = false);
          }
        }),
      );
    }
  }

  /// The side inset that puts header content, body and actions in one
  /// centred column at most [_contentMaxWidth] wide.
  static double _side(BoxConstraints constraints) => constraints.hasBoundedWidth
      ? math.max(_pad, (constraints.maxWidth - _contentMaxWidth) / 2)
      : _pad;

  @override
  Widget build(BuildContext context) {
    final fullPage = widget.placement == FaErrorPlacement.fullPage;
    final statusBar = MediaQuery.paddingOf(context).top;
    Widget frame = LayoutBuilder(builder: _layout);
    frame = fullPage
        ? Material(
            color: Theme.of(context).scaffoldBackgroundColor,
            // The band paints under the status bar; _header pads its content.
            child: SafeArea(
              top: false,
              child: Stack(
                fit: StackFit.passthrough,
                children: [
                  frame,
                  // Keeps the band's tint behind the status bar icons when
                  // the page scrolls.
                  if (statusBar > 0)
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: statusBar,
                      child: IgnorePointer(
                        child: ColoredBox(
                          color:
                              FaErrorLook.of(context).headerTint(widget.tone),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          )
        : Material(type: MaterialType.transparency, child: frame);
    _whiteStatusIcons = false;
    if (fullPage && statusBar > 0) {
      // The band sits behind the status bar, so its icons must contrast.
      // Below a host's SafeArea it doesn't, and the host's style stands.
      final band = FaErrorLook.of(context).headerTint(widget.tone);
      final brightness = ThemeData.estimateBrightnessForColor(band);
      _whiteStatusIcons = brightness == Brightness.dark;
      frame = AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarBrightness: brightness,
          statusBarIconBrightness: brightness == Brightness.dark
              ? Brightness.light
              : Brightness.dark,
        ),
        child: frame,
      );
    }
    return Semantics(
      identifier: FaErrorIds.screen(widget.screenId),
      container: true,
      child: frame,
    );
  }

  Widget _layout(BuildContext context, BoxConstraints constraints) {
    final look = FaErrorLook.of(context);
    final side = _side(constraints);
    final compact =
        !constraints.hasBoundedHeight || constraints.maxHeight < _compactBelow;
    final body = [
      if (!compact && widget.visual != null) widget.visual!,
      ...widget.notices,
      if (_accountDetails.isNotEmpty)
        FaErrorDetailsCard(details: _accountDetails),
    ];
    final top = [
      _header(
        context,
        look,
        side,
        full: !compact && widget.placement == FaErrorPlacement.fullPage,
      ),
      if (body.isNotEmpty)
        Padding(
          padding: EdgeInsets.fromLTRB(side, _pad, side, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, part) in body.indexed) ...[
                if (i > 0) const SizedBox(height: 12),
                part,
              ],
            ],
          ),
        ),
    ];
    if (compact) {
      final column = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [...top, _actions(side)],
      );
      return constraints.hasBoundedHeight
          ? SingleChildScrollView(primary: false, child: column)
          : column;
    }
    // Only the actions sit in SliverFillRemaining, which sizes its child
    // from intrinsic height. The header and body sit in a box adapter, so a
    // visual or notice need not support intrinsics (a LayoutBuilder is fine).
    return CustomScrollView(
      // Hosts may already own the primary controller.
      primary: false,
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: top,
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [const Spacer(), _actions(side)],
          ),
        ),
      ],
    );
  }

  Widget _header(
    BuildContext context,
    FaErrorLook look,
    double side, {
    required bool full,
  }) {
    final host = FaErrorHost.of(context);
    // This page's own route: a sheet opened over it must not show the arrow.
    final back = full && (ModalRoute.canPopOf(context) ?? false);
    final contextTitle = full ? widget.contextTitle ?? host.contextTitle : null;
    final contextSubtitle =
        full ? widget.contextSubtitle ?? host.contextSubtitle : null;
    final listen = _canSpeak && widget.speech.isNotEmpty;
    final reason = widget.reason;
    // The warning band is the company's primary, so all its text switches.
    final onBand =
        widget.tone == FaErrorTone.warning ? look.onWarningBand : null;
    final statusBar = widget.placement == FaErrorPlacement.fullPage
        ? MediaQuery.paddingOf(context).top
        : 0.0;
    return Material(
      color: look.headerTint(widget.tone),
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(side, 12 + statusBar, side, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (back ||
                contextTitle != null ||
                contextSubtitle != null ||
                listen)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    if (back) _back(context, onBand ?? look.textPrimary),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (contextTitle != null)
                            Text(
                              contextTitle,
                              style: look.contextTitle.copyWith(color: onBand),
                            ),
                          if (contextSubtitle != null)
                            Text(
                              contextSubtitle,
                              style:
                                  look.contextSubtitle.copyWith(color: onBand),
                            ),
                        ],
                      ),
                    ),
                    if (listen) _listenPill(look, host),
                  ],
                ),
              ),
            Text(widget.title, style: look.title.copyWith(color: onBand)),
            if (reason != null) ...[
              const SizedBox(height: 6),
              Text(
                reason,
                style: look.reason.copyWith(color: onBand),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _back(BuildContext context, Color color) => Semantics(
        container: true,
        button: true,
        identifier: FaErrorIds.back,
        label: Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        )?.backButtonTooltip,
        // No Tooltip: it needs an Overlay, and the frame may sit above one.
        child: InkResponse(
          onTap: widget.onBack ?? () => unawaited(Navigator.maybePop(context)),
          radius: 24,
          child: SizedBox.square(
            dimension: 48,
            // Its IconData has matchTextDirection, so it flips in RTL.
            child: Icon(
              Icons.arrow_back,
              size: 22,
              color: color,
            ),
          ),
        ),
      );

  Widget _listenPill(FaErrorLook look, FaErrorHostData host) => Semantics(
        container: true,
        button: true,
        identifier: FaErrorIds.listen,
        // A 48 dp hit area around the smaller pill. A tap on the pill goes to
        // its InkWell (the inner recognizer wins), one beside it to this one.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _toggleListen,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Material(
                color: look.surface,
                shape: StadiumBorder(side: BorderSide(color: look.accent)),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: _toggleListen,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _speaking
                              ? Icons.stop_rounded
                              : Icons.volume_up_rounded,
                          size: 16,
                          color: look.accent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _speaking
                              ? host.strings.stopListening
                              : host.strings.listen,
                          style: look.link,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _actions(double side) {
    final buttons = [
      if (widget.primary case final a?)
        FaErrorButton(a,
            kind: FaErrorButtonKind.filled, id: FaErrorIds.primary),
      if (widget.secondary case final a?)
        FaErrorButton(
          a,
          kind: FaErrorButtonKind.outlined,
          id: FaErrorIds.secondary,
        ),
      if (widget.link case final a?)
        FaErrorButton(a, kind: FaErrorButtonKind.link, id: FaErrorIds.link),
    ];
    if (buttons.isEmpty) {
      return const SizedBox(height: _pad);
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(side, 24, side, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, button) in buttons.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            button,
          ],
        ],
      ),
    );
  }
}
