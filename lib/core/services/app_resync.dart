import 'dart:async';
import 'package:flutter/foundation.dart';

/// One place that says "the app may have missed things: fetch them again".
///
/// Triggered when the network comes back, when the socket reconnects, and when the app returns from
/// the background. Controllers subscribe and refresh only their own data. Calls are debounced so a
/// burst of triggers (socket reconnect + network recovered + resume) causes a single refresh.
class AppResync {
  AppResync._();

  static final StreamController<String> _controller = StreamController<String>.broadcast();
  static Timer? _debounce;
  static String _pendingReason = '';
  static DateTime? _lastFiredAt;

  /// Minimum gap between two resyncs.
  static const Duration minGap = Duration(seconds: 5);

  static Stream<String> get stream => _controller.stream;

  static void trigger(String reason) {
    _pendingReason = reason;
    if (_debounce?.isActive ?? false) return;

    final last = _lastFiredAt;
    final wait = last == null
        ? const Duration(milliseconds: 400)
        : (() {
            final since = DateTime.now().difference(last);
            return since >= minGap ? const Duration(milliseconds: 400) : minGap - since;
          })();

    _debounce = Timer(wait, () {
      _lastFiredAt = DateTime.now();
      debugPrint('[Resync] $_pendingReason');
      if (!_controller.isClosed) _controller.add(_pendingReason);
    });
  }
}
