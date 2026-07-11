import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:studiopass/core/constants/api_endpoints.dart';
import 'shared_prefs.dart';

class ApiService {
  // Base URL from .env file
  static String get baseUrl => dotenv.get(
    'BASE_URL',
    fallback: 'http://10.0.2.2:5003/api/v1',
  );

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
    final refreshed = await refreshAccessToken();
    if (refreshed) return true; // Token refreshed, retry caller should re-invoke
    // Refresh failed — clear session and redirect to login
    await SharedPrefs.clearSession();
    return false;
  }

  // GET Request
  static Future<http.Response> get(String endpoint) async {
    final url = Uri.parse('$baseUrl$endpoint');
    var response = await http.get(url, headers: _getHeaders());
    if (response.statusCode == 401) {
      if (await _handle401()) {
        response = await http.get(url, headers: _getHeaders());
      }
    }
    return response;
  }

  // POST Request
  static Future<http.Response> post(String endpoint, dynamic body) async {
    final url = Uri.parse('$baseUrl$endpoint');
    var response = await http.post(url, headers: _getHeaders(), body: jsonEncode(body));
    if (response.statusCode == 401) {
      if (await _handle401()) {
        response = await http.post(url, headers: _getHeaders(), body: jsonEncode(body));
      }
    }
    return response;
  }

  // PUT Request
  static Future<http.Response> put(String endpoint, dynamic body) async {
    final url = Uri.parse('$baseUrl$endpoint');
    var response = await http.put(url, headers: _getHeaders(), body: jsonEncode(body));
    if (response.statusCode == 401) {
      if (await _handle401()) {
        response = await http.put(url, headers: _getHeaders(), body: jsonEncode(body));
      }
    }
    return response;
  }

  // DELETE Request
  static Future<http.Response> delete(String endpoint) async {
    final url = Uri.parse('$baseUrl$endpoint');
    var response = await http.delete(url, headers: _getHeaders());
    if (response.statusCode == 401) {
      if (await _handle401()) {
        response = await http.delete(url, headers: _getHeaders());
      }
    }
    return response;
  }

  // PATCH Request
  static Future<http.Response> patch(String endpoint, dynamic body) async {
    final url = Uri.parse('$baseUrl$endpoint');
    var response = await http.patch(url, headers: _getHeaders(), body: jsonEncode(body));
    if (response.statusCode == 401) {
      if (await _handle401()) {
        response = await http.patch(url, headers: _getHeaders(), body: jsonEncode(body));
      }
    }
    return response;
  }

  // Multipart file upload
  static Future<http.Response> uploadFile(String endpoint, File file, {String fieldName = 'image'}) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final token = SharedPrefs.getToken();
    final request = http.MultipartRequest('POST', url);
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.files.add(await http.MultipartFile.fromPath(fieldName, file.path));
    final streamedResponse = await request.send();
    return await http.Response.fromStream(streamedResponse);
  }

  // Error Handling Helper (Optional but recommended)
  static dynamic handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      throw Exception('API Error: ${response.statusCode} - ${response.body}');
    }
  }

  // Refresh Token Request
  static Future<bool> refreshAccessToken() async {
    final refreshToken = SharedPrefs.getRefreshToken();
    if (refreshToken == null) return false;

    try {
      final url = Uri.parse('$baseUrl${ApiEndpoints.refreshAccessToken}');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"refreshToken": refreshToken}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final newAccessToken = data['data']['accessToken'];
          // Update only the access token in session
          final userData = SharedPrefs.getUserData();
          if (userData != null) {
            await SharedPrefs.saveSession(
              accessToken: newAccessToken,
              refreshToken: refreshToken,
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
