import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studiopass/core/services/api_service.dart';
import 'package:studiopass/core/services/network_health.dart';
import 'package:studiopass/core/services/shared_prefs.dart';

/// Builds an unsigned JWT-shaped token (the app only reads the payload; the server checks the signature).
String fakeJwt(Map<String, dynamic> payload) {
  String part(Map<String, dynamic> m) => base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  return '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part(payload)}.signature';
}

int nowSeconds() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

Future<void> storeToken(String? token) async {
  SharedPreferences.setMockInitialValues({if (token != null) 'auth_token': token});
  await SharedPrefs.init();
}

void main() {
  group('access token expiry (decides whether the splash screen must call the server)', () {
    test('a token valid for days does not need a refresh', () async {
      await storeToken(fakeJwt({'exp': nowSeconds() + 3 * 24 * 3600}));
      expect(ApiService.accessTokenNeedsRefresh(), isFalse);
    });

    test('a token about to expire needs a refresh', () async {
      await storeToken(fakeJwt({'exp': nowSeconds() + 60}));
      expect(ApiService.accessTokenNeedsRefresh(), isTrue);
    });

    test('an expired token needs a refresh', () async {
      await storeToken(fakeJwt({'exp': nowSeconds() - 10}));
      expect(ApiService.accessTokenNeedsRefresh(), isTrue);
      expect(ApiService.accessTokenSecondsLeft()! < 0, isTrue);
    });

    test('no token, or one that cannot be read, needs a refresh (the safe default)', () async {
      await storeToken(null);
      expect(ApiService.accessTokenNeedsRefresh(), isTrue);
      await storeToken('not-a-jwt');
      expect(ApiService.accessTokenNeedsRefresh(), isTrue);
      await storeToken(fakeJwt({'userId': 'u1'})); // no exp
      expect(ApiService.accessTokenNeedsRefresh(), isTrue);
    });

    test('claims are read from the token (the session id decides which force-logout is for this device)', () async {
      await storeToken(fakeJwt({'exp': nowSeconds() + 3600, 'sid': 'session-42', 'userId': 'u1'}));
      expect(ApiService.accessTokenClaim('sid'), 'session-42');
      expect(ApiService.accessTokenClaim('missing'), isNull);
    });
  });

  group('errors keep the old text format so existing catch blocks still work', () {
    test('ApiException prints like Exception(message)', () {
      expect(ApiException('Insufficient credits').toString(), 'Exception: Insufficient credits');
      expect(ApiService.friendlyError(ApiException('No active show')), 'No active show');
    });

    test('handleResponse throws ApiException with the status and the server code', () {
      final response = http.Response(jsonEncode({'success': false, 'message': 'Session revoked', 'code': 'SESSION_REVOKED'}), 401);
      try {
        ApiService.handleResponse(response);
        fail('should have thrown');
      } on ApiException catch (e) {
        expect(e.statusCode, 401);
        expect(e.code, 'SESSION_REVOKED');
        expect(e.message, 'Session revoked');
      }
    });

    test('handleResponse falls back to the status code when the body is not JSON', () {
      expect(
        () => ApiService.handleResponse(http.Response('<html>Bad gateway</html>', 502)),
        throwsA(isA<ApiException>().having((e) => e.message, 'message', 'API Error: 502')),
      );
    });

    test('successful responses are decoded', () {
      final result = ApiService.handleResponse(http.Response(jsonEncode({'success': true, 'data': 1}), 200));
      expect(result['data'], 1);
    });
  });

  group('network health (what the offline banner is based on)', () {
    setUp(() {
      NetworkHealth.recordAnswer(100); // reset to reachable, not slow
      NetworkHealth.recordAnswer(100);
      NetworkHealth.recordAnswer(100);
    });

    test('one failure is a blip, two in a row mean unreachable', () {
      NetworkHealth.recordFailure();
      expect(NetworkHealth.reachable.value, isTrue);
      NetworkHealth.recordFailure();
      expect(NetworkHealth.reachable.value, isFalse);
    });

    test('any answer (even a slow one) makes the server reachable again', () {
      NetworkHealth.recordFailure();
      NetworkHealth.recordFailure();
      expect(NetworkHealth.reachable.value, isFalse);
      NetworkHealth.recordAnswer(500);
      expect(NetworkHealth.reachable.value, isTrue);
    });

    test('slow only after three slow answers in a row', () {
      NetworkHealth.recordAnswer(9000);
      NetworkHealth.recordAnswer(9000);
      expect(NetworkHealth.slow.value, isFalse);
      NetworkHealth.recordAnswer(9000);
      expect(NetworkHealth.slow.value, isTrue);
      NetworkHealth.recordAnswer(300); // one fast answer ends it
      expect(NetworkHealth.slow.value, isFalse);
    });
  });

  group('logout clears the user, keeps the device settings', () {
    test('clearUserScope removes tokens, profile and caches but not unrelated keys', () async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'a',
        'refresh_token': 'r',
        'user_data': '{"id":"u1"}',
        'is_logged_in': true,
        'favourite_stations': ['s1'],
        'cached_stations_v1': '{}',
        'pending_end_call_id': 'c1',
        'some_device_setting': 'keep-me',
      });
      await SharedPrefs.init();

      await SharedPrefs.clearUserScope();

      expect(SharedPrefs.getToken(), isNull);
      expect(SharedPrefs.getRefreshToken(), isNull);
      expect(SharedPrefs.getUserData(), isNull);
      expect(SharedPrefs.isLoggedIn(), isFalse);
      expect(SharedPrefs.getFavouriteStations(), isEmpty);
      expect(SharedPrefs.getStationListCache('radio'), isNull);
      expect(SharedPrefs.getPendingEndCall(), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('some_device_setting'), 'keep-me');
    });
  });
}
