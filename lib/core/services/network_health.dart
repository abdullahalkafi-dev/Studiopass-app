import 'package:get/get.dart';
import 'app_resync.dart';

/// What the app actually experiences on the network, measured from real requests.
///
/// `connectivity_plus` only says "a network interface is up" (Wi-Fi without internet still counts), so
/// this tracks request outcomes instead: two failed attempts in a row mean the server cannot be
/// reached; three slow answers in a row mean the connection is poor. Any HTTP answer, even an error
/// status, proves the server is reachable.
class NetworkHealth {
  NetworkHealth._();

  /// False after two consecutive network-level failures (timeout / no route), true after any answer.
  static final reachable = true.obs;

  /// True when the last three requests each took longer than [slowThreshold].
  static final slow = false.obs;

  static const Duration slowThreshold = Duration(seconds: 8);

  static int _consecutiveFailures = 0;
  static final List<int> _recentMs = <int>[];

  static void recordAnswer(int elapsedMs) {
    _consecutiveFailures = 0;
    final wasReachable = reachable.value;
    reachable.value = true;

    _recentMs.add(elapsedMs);
    if (_recentMs.length > 3) _recentMs.removeAt(0);
    slow.value = _recentMs.length == 3 &&
        _recentMs.every((ms) => ms > slowThreshold.inMilliseconds);

    // Coming back from "unreachable": whatever was missed must be fetched again
    if (!wasReachable) AppResync.trigger('network-recovered');
  }

  static void recordFailure() {
    _consecutiveFailures++;
    if (_consecutiveFailures >= 2) reachable.value = false;
  }
}
