import 'dart:async';

import 'package:flutter/material.dart';

abstract class FaState<T extends StatefulWidget> extends State<T> {
  bool _isAlreadyClicked = false;
  static const kDebounceTimeInMilliseconds = 700;

  /// When set, [asyncDebounce] runs only while this returns true instead of
  /// while this state is mounted. The host installs it once at startup.
  static bool Function()? canRunAsync;

  //TODO: need to revist on this
  void debounce(
    VoidCallback callback, {
    Duration delay = const Duration(milliseconds: kDebounceTimeInMilliseconds),
  }) {
    if (_isAlreadyClicked || !mounted) {
      return;
    }
    _isAlreadyClicked = true;
    // Set before the callback, so a callback that throws is released too.
    Timer(delay, () => _isAlreadyClicked = false);
    callback();
  }

  Future<void> asyncDebounce(Future<void> Function() callback) async {
    if (_isAlreadyClicked || !(canRunAsync?.call() ?? mounted)) {
      return;
    }
    _isAlreadyClicked = true;
    try {
      await callback();
    } finally {
      _isAlreadyClicked = false;
    }
  }
}
