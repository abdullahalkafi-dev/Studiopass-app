import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'package:get/get.dart';
import 'shared_prefs.dart';

class ApiService {
  // Base URL from .env file
  static String get baseUrl => dotenv.get(
    'BASE_URL',
    fallback: 'http://10.0.2.2:5003/api/v1',
  );

  /// Africa-network-safe timeouts (2G/3G).
  static const Duration _connectTimeout = Duration(seconds: 12);
  static const Duration _receiveTimeout = Duration(seconds: 25);
  static const Duration _uploadTimeout = Duration(seconds: 90);

  // Token refresh mutex — prevents concurrent refresh attempts
  static Completer<bool>? _refreshLock;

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

  // Handle 401 Unauthorized — try refresh, then redirect to login
  static Future<bool> _handle401() async {
    if (_refreshLock != null) {
      // Another refresh is already in progress — wait for it
      return await _refreshLock!.future;
    }

    _refreshLock = Completer<bool>();
    try {
      final refreshed = await refreshAccessToken();
      if (refreshed) {
        _refreshLock!.complete(true);
        return true;
      }
      _refreshLock!.complete(false);
      await SharedPrefs.clearSession();
      try {
        Get.offAllNamed('/login');
      } catch (_) {}
      return false;
    } catch (e) {
      _refreshLock!.completeError(e);
      rethrow;
    } finally {
      _refreshLock = null;
    }
  }

  // GET Request
  static Future<http.Response> get(String endpoint) async {
    final url = Uri.parse('$baseUrl$endpoint');
    _logRequest('GET', endpoint);
    final sw = Stopwatch()..start();
    var response = await http
        .get(url, headers: _getHeaders())
        .timeout(_receiveTimeout);
    sw.stop();
    _logResponse('GET', endpoint, response, sw.elapsedMilliseconds);
    if (response.statusCode == 401) {
      if (await _handle401()) {
        _logRequest('GET', endpoint);
        final sw2 = Stopwatch()..start();
        response = await http
            .get(url, headers: _getHeaders())
            .timeout(_receiveTimeout);
        sw2.stop();
        _logResponse('GET', endpoint, response, sw2.elapsedMilliseconds);
      }
    }
    return response;
  }

  // POST Request
  static Future<http.Response> post(String endpoint, dynamic body) async {
    final url = Uri.parse('$baseUrl$endpoint');
    _logRequest('POST', endpoint, body: body);
    final sw = Stopwatch()..start();
    var response = await http
        .post(url, headers: _getHeaders(), body: jsonEncode(body))
        .timeout(_receiveTimeout);
    sw.stop();
    _logResponse('POST', endpoint, response, sw.elapsedMilliseconds);
    if (response.statusCode == 401) {
      if (await _handle401()) {
        _logRequest('POST', endpoint, body: body);
        final sw2 = Stopwatch()..start();
        response = await http
            .post(url, headers: _getHeaders(), body: jsonEncode(body))
            .timeout(_receiveTimeout);
        sw2.stop();
        _logResponse('POST', endpoint, response, sw2.elapsedMilliseconds);
      }
    }
    return response;
  }

  // PUT Request
  static Future<http.Response> put(String endpoint, dynamic body) async {
    final url = Uri.parse('$baseUrl$endpoint');
    _logRequest('PUT', endpoint, body: body);
    final sw = Stopwatch()..start();
    var response = await http
        .put(url, headers: _getHeaders(), body: jsonEncode(body))
        .timeout(_receiveTimeout);
    sw.stop();
    _logResponse('PUT', endpoint, response, sw.elapsedMilliseconds);
    if (response.statusCode == 401) {
      if (await _handle401()) {
        _logRequest('PUT', endpoint, body: body);
        final sw2 = Stopwatch()..start();
        response = await http
            .put(url, headers: _getHeaders(), body: jsonEncode(body))
            .timeout(_receiveTimeout);
        sw2.stop();
        _logResponse('PUT', endpoint, response, sw2.elapsedMilliseconds);
      }
    }
    return response;
  }

  // DELETE Request
  static Future<http.Response> delete(String endpoint) async {
    final url = Uri.parse('$baseUrl$endpoint');
    _logRequest('DELETE', endpoint);
    final sw = Stopwatch()..start();
    var response = await http
        .delete(url, headers: _getHeaders())
        .timeout(_receiveTimeout);
    sw.stop();
    _logResponse('DELETE', endpoint, response, sw.elapsedMilliseconds);
    if (response.statusCode == 401) {
      if (await _handle401()) {
        _logRequest('DELETE', endpoint);
        final sw2 = Stopwatch()..start();
        response = await http
            .delete(url, headers: _getHeaders())
            .timeout(_receiveTimeout);
        sw2.stop();
        _logResponse('DELETE', endpoint, response, sw2.elapsedMilliseconds);
      }
    }
    return response;
  }

  // PATCH Request
  static Future<http.Response> patch(String endpoint, dynamic body) async {
    final url = Uri.parse('$baseUrl$endpoint');
    _logRequest('PATCH', endpoint, body: body);
    final sw = Stopwatch()..start();
    var response = await http
        .patch(url, headers: _getHeaders(), body: jsonEncode(body))
        .timeout(_receiveTimeout);
    sw.stop();
    _logResponse('PATCH', endpoint, response, sw.elapsedMilliseconds);
    if (response.statusCode == 401) {
      if (await _handle401()) {
        _logRequest('PATCH', endpoint, body: body);
        final sw2 = Stopwatch()..start();
        response = await http
            .patch(url, headers: _getHeaders(), body: jsonEncode(body))
            .timeout(_receiveTimeout);
        sw2.stop();
        _logResponse('PATCH', endpoint, response, sw2.elapsedMilliseconds);
      }
    }
    return response;
  }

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
    final effectiveTimeout = timeout ?? _uploadTimeout;
    final streamedResponse = await request.send().timeout(effectiveTimeout);
    final response = await http.Response.fromStream(streamedResponse)
        .timeout(effectiveTimeout);
    sw.stop();
    _logResponse('UPLOAD ($method)', endpoint, response, sw.elapsedMilliseconds);
    return response;
  }

  // Error Handling Helper (Optional but recommended)
  static dynamic handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      String message = 'API Error: ${response.statusCode}';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['message'] != null) {
          message = decoded['message'].toString();
        }
      } catch (_) {}
      throw Exception(message);
    }
  }

  /// Friendly message for network/timeout failures (2G/3G).
  static String friendlyError(Object e) {
    if (e is TimeoutException) {
      return 'Network is slow. Please try again.';
    }
    final msg = e.toString();
    if (msg.contains('SocketException') ||
        msg.contains('Connection refused') ||
        msg.contains('Connection reset')) {
      return 'No internet connection. Check your network and retry.';
    }
    if (msg.contains('Exception: ')) {
      return msg.replaceFirst('Exception: ', '');
    }
    return msg;
  }

  // Refresh Token Request
  static Future<bool> refreshAccessToken() async {
    final refreshToken = SharedPrefs.getRefreshToken();
    if (refreshToken == null) return false;

    try {
      final url = Uri.parse('$baseUrl${ApiEndpoints.refreshAccessToken}');
      _logRequest('REFRESH', ApiEndpoints.refreshAccessToken);
      final sw = Stopwatch()..start();
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"refreshToken": refreshToken}),
      ).timeout(_receiveTimeout);
      sw.stop();
      _logResponse('REFRESH', ApiEndpoints.refreshAccessToken, response, sw.elapsedMilliseconds);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final newAccessToken = data['data']['accessToken'];
          final newRefreshToken = data['data']['refreshToken'] ?? refreshToken;
          // Update both the access token and rotated refresh token in session
          final userData = SharedPrefs.getUserData();
          if (userData != null) {
            await SharedPrefs.saveSession(
              accessToken: newAccessToken,
              refreshToken: newRefreshToken,
              userData: userData,
            );
            return true;
          }
        }
      }
    } catch (e) {
      debugPrint("Token Refresh Error: $e");
    }
    return false;
  }
}
