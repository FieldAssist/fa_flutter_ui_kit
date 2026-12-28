import 'dart:math';

/// Backoff for the "system is down" auto-retry: 15 s, 30 s, 60 s, then 120 s
/// repeating, each with +-20% spread, stopping once 10 minutes would be passed.
class FaRetrySchedule {
  FaRetrySchedule({double Function()? nextDouble})
      : _nextDouble = nextDouble ?? Random().nextDouble;

  static const _base = [15, 30, 60, 120];
  static const _limit = Duration(seconds: 600);

  final double Function() _nextDouble;
  int _i = 0;
  Duration _elapsed = Duration.zero;
  bool _done = false;

  /// The next wait, or null once the total would pass 600 s (and ever after).
  Duration? next() {
    if (_done) return null;
    final base = _base[_i < _base.length ? _i : _base.length - 1];
    final wait = Duration(
        milliseconds: (base * 1000 * (0.8 + 0.4 * _nextDouble())).round());
    if (_elapsed + wait > _limit) {
      _done = true;
      return null;
    }
    _i++;
    _elapsed += wait;
    return wait;
  }
}
