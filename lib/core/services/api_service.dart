import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'network_health.dart';
import 'session_manager.dart';
import 'shared_prefs.dart';

/// Result of asking the server for a new access token.
///
/// The three outcomes must be told apart: only [rejected] means the session is really over.
/// [unavailable] (no signal, timeout, server restarting, rate limited) must never log the user out.
enum RefreshResult { ok, rejected, unavailable }

/// Error thrown for any non-2xx answer. `toString()` keeps the old `Exception: <message>` format so
/// the many `e.toString().contains(...)` / `replaceFirst('Exception: ', '')` checks keep working.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  /// Machine-readable reason from the server (e.g. TOKEN_EXPIRED), when it sends one.
  final String? code;

  ApiException(this.message, {this.statusCode, this.code});

  @override
  String toString() => 'Exception: $message';
}

class ApiService {
  // Base URL from .env file
  static String get baseUrl => dotenv.get(
    'BASE_URL',
    fallback: 'http://10.0.2.2:5003/api/v1',
  );

  /// Africa-network-safe timeouts (2G/3G).
  static const Duration _connectTimeout = Duration(seconds: 15);
  static const Duration _receiveTimeout = Duration(seconds: 25);
  static const Duration _uploadTimeout = Duration(seconds: 90);

  /// One client for the whole app, so the connect timeout really applies to every request.
  static final http.Client _client = IOClient(HttpClient()..connectionTimeout = _connectTimeout);

  /// Pauses before retrying a GET that got no answer at all (attempt 1 -> 2 -> 3).
  static const List<Duration> _getRetryDelays = [
    Duration(milliseconds: 600),
    Duration(milliseconds: 1500),
  ];

  // Token refresh mutex — everyone who needs a new token waits for the same single attempt
  static Completer<RefreshResult>? _refreshLock;

  // ── API Logger ──────────────────────────────────────────────────────────
  static void _logRequest(String method, String endpoint, {dynamic body}) {
    if (!kDebugMode) return;
    final bodyStr = body != null ? _prettyJson(body) : '';
    debugPrint(
      '──────────────────────────────────────────────────\n'
      '📤 $method $endpoint\n'
      '${bodyStr.isNotEmpty ? '   Body: $bodyStr' : ''}'
      '\n──────────────────────────────────────────────────',
    );
  }

  static void _logResponse(String method, String endpoint, http.Response response, int ms) {
    if (!kDebugMode) return;
    final status = response.statusCode;
    final icon = status >= 200 && status < 300 ? '✅' : status == 401 ? '🔒' : '❌';
    final body = _tryPrettyJson(response.body);
    debugPrint(
      '──────────────────────────────────────────────────\n'
      '$icon $status $method $endpoint (${ms}ms)\n'
      '   $body\n'
      '──────────────────────────────────────────────────',
    );
  }

  static String _prettyJson(dynamic data) {
    try {
      final object = data is String ? jsonDecode(data) : data;
      return const JsonEncoder.withIndent('   ').convert(object);
    } catch (_) {
      return data.toString();
    }
  }

  static String _tryPrettyJson(String raw) {
    try {
      final object = jsonDecode(raw);
      return const JsonEncoder.withIndent('   ').convert(object);
    } catch (_) {
      return raw;
    }
  }
  // ────────────────────────────────────────────────────────────────────────

  // Default Headers
  static Map<String, String> _getHeaders() {
    final token = SharedPrefs.getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ── Access token helpers ────────────────────────────────────────────────

  static Map<String, dynamic>? _accessTokenPayload() {
    final token = SharedPrefs.getToken();
    if (token == null) return null;
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      return payload is Map<String, dynamic> ? payload : null;
    } catch (_) {
      return null;
    }
  }

  /// A claim from the stored access token (for example `sid`, the device session id), or null.
  static String? accessTokenClaim(String name) => _accessTokenPayload()?[name]?.toString();

  /// Seconds until the stored access token expires (negative = already expired), or null when the
  /// token is missing or cannot be read.
  static int? accessTokenSecondsLeft() {
    final exp = _accessTokenPayload()?['exp'];
    if (exp is! num) return null;
    return exp.toInt() - DateTime.now().millisecondsSinceEpoch ~/ 1000;
  }

  /// True when the access token is missing, unreadable, expired or about to expire.
  static bool accessTokenNeedsRefresh({int skewSeconds = 300}) {
    final left = accessTokenSecondsLeft();
    return left == null || left < skewSeconds;
  }

  // ── Requests ────────────────────────────────────────────────────────────

  /// Sends one request, reporting how the network behaved (see [NetworkHealth]).
  static Future<http.Response> _timed(Future<http.Response> Function() send) async {
    final sw = Stopwatch()..start();
    try {
      final response = await send().timeout(_receiveTimeout);
      NetworkHealth.recordAnswer(sw.elapsedMilliseconds);
      return response;
    } on TimeoutException {
      NetworkHealth.recordFailure();
      rethrow;
    } on SocketException {
      NetworkHealth.recordFailure();
      rethrow;
    } on http.ClientException {
      NetworkHealth.recordFailure();
      rethrow;
    }
  }

  static bool _isNoAnswer(Object e) =>
      e is TimeoutException || e is SocketException || e is http.ClientException;

  /// Shared request path: one retry after a token refresh on 401, and (GET only) retries when no
  /// answer arrives at all. POST/PUT/PATCH/DELETE are never repeated automatically: the server may
  /// already have acted on them.
  static Future<http.Response> _request(
    String method,
    String endpoint, {
    dynamic body,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final hasBody = method == 'POST' || method == 'PUT' || method == 'PATCH';

    // Headers are read here, at send time, so a retry after a refresh carries the new token.
    Future<http.Response> send() {
      final headers = _getHeaders();
      switch (method) {
        case 'GET':
          return _client.get(url, headers: headers);
        case 'POST':
          return _client.post(url, headers: headers, body: jsonEncode(body));
        case 'PUT':
          return _client.put(url, headers: headers, body: jsonEncode(body));
        case 'PATCH':
          return _client.patch(url, headers: headers, body: jsonEncode(body));
        case 'DELETE':
          return _client.delete(url, headers: headers);
      }
      throw ArgumentError('Unsupported method $method');
    }

    Future<http.Response> attempt() async {
      _logRequest(method, endpoint, body: hasBody ? body : null);
      final sw = Stopwatch()..start();
      final response = await _timed(send);
      _logResponse(method, endpoint, response, sw.elapsedMilliseconds);
      return response;
    }

    var response = await _withGetRetries(method, attempt);

    if (response.statusCode == 401 && await _handle401()) {
      response = await _withGetRetries(method, attempt);
    }
    return response;
  }

  static Future<http.Response> _withGetRetries(
    String method,
    Future<http.Response> Function() attempt,
  ) async {
    if (method != 'GET') return attempt();
    for (var i = 0;; i++) {
      try {
        return await attempt();
      } catch (e) {
        if (!_isNoAnswer(e) || i >= _getRetryDelays.length) rethrow;
        debugPrint('[Api] GET got no answer (${e.runtimeType}), retrying in ${_getRetryDelays[i].inMilliseconds}ms');
        await Future.delayed(_getRetryDelays[i]);
      }
    }
  }

  // Handle 401 Unauthorized — refresh; only a REJECTED refresh ends the session
  static Future<bool> _handle401() async {
    // Not signed in (for example a wrong code on the login screen): nothing to refresh, nothing to end
    if (!SharedPrefs.isLoggedIn()) return false;
    final result = await refreshSession();
    if (result == RefreshResult.rejected) {
      unawaited(SessionManager.logout(notifyServer: false));
    }
    return result == RefreshResult.ok;
  }

  static Future<http.Response> get(String endpoint) => _request('GET', endpoint);

  static Future<http.Response> post(String endpoint, dynamic body) =>
      _request('POST', endpoint, body: body);

  static Future<http.Response> put(String endpoint, dynamic body) =>
      _request('PUT', endpoint, body: body);

  static Future<http.Response> delete(String endpoint) => _request('DELETE', endpoint);

  static Future<http.Response> patch(String endpoint, dynamic body) =>
      _request('PATCH', endpoint, body: body);

  // Multipart file upload
  static Future<http.Response> uploadFile(
    String endpoint,
    File file, {
    String method = 'POST',
    String fieldName = 'image',
    Map<String, String>? fields,
    Duration? timeout,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final effectiveTimeout = timeout ?? _uploadTimeout;

    // A multipart request can be sent only once, so every attempt builds its own
    Future<http.Response> attempt() async {
      final token = SharedPrefs.getToken();
      final request = http.MultipartRequest(method, url);
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      if (fields != null) {
        request.fields.addAll(fields);
      }
      request.files.add(await http.MultipartFile.fromPath(fieldName, file.path));
      _logRequest('UPLOAD ($method)', endpoint, body: {'field': fieldName, 'file': file.path, 'fields': fields});
      final sw = Stopwatch()..start();
      try {
        final streamed = await _client.send(request).timeout(effectiveTimeout);
        final response = await http.Response.fromStream(streamed).timeout(effectiveTimeout);
        NetworkHealth.recordAnswer(sw.elapsedMilliseconds);
        _logResponse('UPLOAD ($method)', endpoint, response, sw.elapsedMilliseconds);
        return response;
      } catch (e) {
        if (_isNoAnswer(e)) NetworkHealth.recordFailure();
        rethrow;
      }
    }

    http.Response response;
    try {
      response = await attempt();
    } catch (e) {
      // The connection could not even be used (not a slow upload): one more try is safe
      if (e is! SocketException && e is! http.ClientException) rethrow;
      await Future.delayed(const Duration(seconds: 1));
      response = await attempt();
    }

    if (response.statusCode == 401 && await _handle401()) {
      response = await attempt();
    }
    return response;
  }

  // Error Handling Helper
  static dynamic handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      String message = 'API Error: ${response.statusCode}';
      String? code;
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          if (decoded['message'] != null) message = decoded['message'].toString();
          if (decoded['code'] != null) code = decoded['code'].toString();
        }
      } catch (_) {}
      throw ApiException(message, statusCode: response.statusCode, code: code);
    }
  }

  /// Friendly message for network/timeout failures (2G/3G).
  static String friendlyError(Object e) {
    if (e is TimeoutException) {
      return 'Network is slow. Please try again.';
    }
    final msg = e.toString();
    if (msg.contains('SocketException') ||
        msg.contains('ClientException') ||
        msg.contains('Connection refused') ||
        msg.contains('Connection reset')) {
      return 'No internet connection. Check your network and retry.';
    }
    if (msg.contains('Exception: ')) {
      return msg.replaceFirst('Exception: ', '');
    }
    return msg;
  }

  // ── Refresh token ───────────────────────────────────────────────────────

  /// Gets a new access token. All callers share one attempt. The caller decides what to do with the
  /// result; in particular only [RefreshResult.rejected] justifies ending the session.
  static Future<RefreshResult> refreshSession() {
    final running = _refreshLock;
    if (running != null) return running.future;

    final lock = Completer<RefreshResult>();
    _refreshLock = lock;
    _requestNewTokens().then(lock.complete).catchError((Object _) {
      lock.complete(RefreshResult.unavailable);
    }).whenComplete(() => _refreshLock = null);
    return lock.future;
  }

  /// Kept for older call sites: true only when a new token was obtained.
  static Future<bool> refreshAccessToken() async => await refreshSession() == RefreshResult.ok;

  static Future<RefreshResult> _requestNewTokens() async {
    final refreshToken = SharedPrefs.getRefreshToken();
    // Nothing to refresh with: this session cannot be recovered
    if (refreshToken == null) return RefreshResult.rejected;

    try {
      final url = Uri.parse('$baseUrl${ApiEndpoints.refreshAccessToken}');
      _logRequest('REFRESH', ApiEndpoints.refreshAccessToken);
      final sw = Stopwatch()..start();
      final response = await _client
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({"refreshToken": refreshToken}),
          )
          .timeout(_receiveTimeout);
      NetworkHealth.recordAnswer(sw.elapsedMilliseconds);
      _logResponse('REFRESH', ApiEndpoints.refreshAccessToken, response, sw.elapsedMilliseconds);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map && data['success'] == true && data['data'] is Map) {
          final newAccessToken = data['data']['accessToken'];
          final newRefreshToken = data['data']['refreshToken'] ?? refreshToken;
          if (newAccessToken is String && newAccessToken.isNotEmpty) {
            // Store BEFORE anything else uses it: the server has already retired the old token
            await SharedPrefs.saveSession(
              accessToken: newAccessToken,
              refreshToken: newRefreshToken as String,
              userData: SharedPrefs.getUserData() ?? <String, dynamic>{},
            );
            return RefreshResult.ok;
          }
        }
        return RefreshResult.unavailable;
      }

      // The server understood the token and refused it: the session is over
      if (response.statusCode == 400 ||
          response.statusCode == 401 ||
          response.statusCode == 403 ||
          response.statusCode == 404) {
        return RefreshResult.rejected;
      }
      // 429, 5xx (restart / deploy), anything else: try again later, keep the session
      return RefreshResult.unavailable;
    } catch (e) {
      if (_isNoAnswer(e)) NetworkHealth.recordFailure();
      debugPrint("Token Refresh Error: $e");
      return RefreshResult.unavailable;
    }
  }
}
