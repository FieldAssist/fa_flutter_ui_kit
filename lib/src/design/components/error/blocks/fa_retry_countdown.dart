import 'dart:async';

import 'package:flutter/material.dart';

import '../fa_error_look.dart';
import '../fa_retry_schedule.dart';

/// "Trying again in 17 seconds": ticks each second, calls [onRetry] at zero
/// and starts the next wait. Renders nothing once the schedule is spent.
///
/// Without a [schedule], a countdown built less than 2 minutes after the
/// last one was disposed continues that one's backoff: it starts with the
/// wait that one had drawn, in full, then draws on. So a host that rebuilds
/// the error UI on every retry still gets 15, 30, 60, 120 s and the stop.
class FaRetryCountdown extends StatefulWidget {
  const FaRetryCountdown({
    super.key,
    required this.onRetry,
    required this.template,
    this.schedule,
  });

  final FutureOr<void> Function() onRetry;

  /// Contains `{s}`, replaced by the seconds left.
  final String template;

  /// Read once, in `initState`. Given, it is used as is and never shared.
  final FaRetrySchedule? schedule;

  // ponytail: one shared backoff (schedule, drawn wait, dispose time) per
  // isolate; key these by host or route if two countdowns need their own.
  static FaRetrySchedule? _lastSchedule;
  static Duration? _lastWait;
  static DateTime? _lastDisposed;

  /// Clears the carry-over or, given [seed], makes the next countdown built
  /// without a schedule continue [seed].
  @visibleForTesting
  static void debugResetCarryOver([FaRetrySchedule? seed]) {
    _lastSchedule = seed;
    _lastWait = null;
    _lastDisposed = seed == null ? null : DateTime.now();
  }

  @override
  State<FaRetryCountdown> createState() => _FaRetryCountdownState();
}

class _FaRetryCountdownState extends State<FaRetryCountdown> {
  late final FaRetrySchedule? _given;
  late final FaRetrySchedule _schedule;

  /// The wait drawn last; null once the schedule is spent.
  Duration? _wait;
  Timer? _timer;
  int _left = 0;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final given = _given = widget.schedule;
    final last = FaRetryCountdown._lastSchedule;
    final disposed = FaRetryCountdown._lastDisposed;
    if (given == null &&
        last != null &&
        disposed != null &&
        DateTime.now().difference(disposed) < const Duration(minutes: 2)) {
      _schedule = last;
      // Null (seeded, or spent) draws from the schedule as usual.
      _startWait(FaRetryCountdown._lastWait);
    } else {
      _schedule = given ?? FaRetrySchedule();
      _startWait();
    }
    if (!_done) _timer = Timer.periodic(const Duration(seconds: 1), _tick);
  }

  /// Starts [carried] in full, or else the schedule's next wait.
  void _startWait([Duration? carried]) {
    final wait = _wait = carried ?? _schedule.next();
    if (wait == null) {
      _done = true;
      _timer?.cancel();
    } else {
      _left = (wait.inMilliseconds / 1000).round();
    }
  }

  void _tick(Timer _) {
    if (!mounted) return;
    if (--_left > 0) return setState(() {});
    setState(_startWait);
    widget.onRetry();
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_given == null) {
      FaRetryCountdown._lastSchedule = _schedule;
      FaRetryCountdown._lastWait = _wait;
      FaRetryCountdown._lastDisposed = DateTime.now();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return const SizedBox.shrink();
    final look = FaErrorLook.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.sync, size: 16, color: look.accent),
        const SizedBox(width: 6),
        Flexible(
          child: Text(widget.template.replaceAll('{s}', '$_left'),
              style: look.body),
        ),
      ],
    );
  }
}
