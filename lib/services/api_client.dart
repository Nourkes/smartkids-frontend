import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ApiException implements Exception {
  final int? status;
  final String message;
  final String path;
  ApiException(this.message, {this.status, required this.path});

  @override
  String toString() => 'ApiException($status) $path → $message';
}

class ApiClient {
  final http.Client _client;

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  Uri _uri(String path, [Map<String, String>? query]) {
    final clean = path.replaceFirst(RegExp(r'^/+'), '');
    final base = ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base/$clean').replace(queryParameters: query);
  }

  Map<String, String> _headers([Map<String, String>? extra]) {
    // Merge : ApiConfig.headers + extra (extra override)
    final h = <String, String>{...ApiConfig.headers};
    if (extra != null) h.addAll(extra);
    return h;
  }

  // ---------- Low-level (renvoient http.Response) ----------
  Future<http.Response> get(String path, {Map<String,String>? query, Map<String,String>? headers}) {
    final uri = _uri(path, query);
    if (kDebugMode) debugPrint('GET $uri');
    return _client.get(uri, headers: _headers(headers)).timeout(ApiConfig.timeout);
  }

  Future<http.Response> post(String path, Map<String, dynamic> body, {Map<String,String>? headers}) {
    final uri = _uri(path);
    if (kDebugMode) debugPrint('POST $uri\n${jsonEncode(body)}');
    return _client.post(uri, headers: _headers(headers), body: jsonEncode(body))
        .timeout(ApiConfig.timeout);
  }

  Future<http.Response> patch(String path, Map<String, dynamic> body, {Map<String,String>? headers}) {
    final uri = _uri(path);
    if (kDebugMode) debugPrint('PATCH $uri\n${jsonEncode(body)}');
    return _client.patch(uri, headers: _headers(headers), body: jsonEncode(body))
        .timeout(ApiConfig.timeout);
  }

  Future<http.Response> put(String path, Map<String, dynamic> body, {Map<String,String>? headers}) {
    final uri = _uri(path);
    if (kDebugMode) debugPrint('PUT $uri\n${jsonEncode(body)}');
    return _client.put(uri, headers: _headers(headers), body: jsonEncode(body))
        .timeout(ApiConfig.timeout);
  }

  Future<http.Response> delete(String path, {Map<String,String>? headers}) {
    final uri = _uri(path);
    if (kDebugMode) debugPrint('DELETE $uri');
    return _client.delete(uri, headers: _headers(headers)).timeout(ApiConfig.timeout);
  }

  // ---------- High-level (renvoient JSON décodé) ----------
  Future<Map<String, dynamic>> getJson(String path, {Map<String,String>? query, Map<String,String>? headers}) async {
    final res = await get(path, query: query, headers: headers);
    return _decodeOrThrow(res, path);
  }

  Future<Map<String, dynamic>> postJson(String path, Map<String, dynamic> body, {Map<String,String>? headers}) async {
    final res = await post(path, body, headers: headers);
    return _decodeOrThrow(res, path);
  }

  Future<Map<String, dynamic>> patchJson(String path, Map<String, dynamic> body, {Map<String,String>? headers}) async {
    final res = await patch(path, body, headers: headers);
    return _decodeOrThrow(res, path);
  }

  Future<Map<String, dynamic>> putJson(String path, Map<String, dynamic> body, {Map<String,String>? headers}) async {
    final res = await put(path, body, headers: headers);
    return _decodeOrThrow(res, path);
  }

  // ---------- Utils ----------
  Map<String, dynamic> _decodeOrThrow(http.Response res, String path) {
    // 204 = No Content
    if (res.statusCode == 204 || (res.body.isEmpty)) {
      return <String, dynamic>{};
    }
    // 2xx → JSON
    if (res.statusCode >= 200 && res.statusCode < 300) {
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) return decoded;
        // On normalise : si c’est une liste, on remonte sous "data"
        if (decoded is List) return {'data': decoded};
        return {'value': decoded};
      } catch (e) {
        throw ApiException('Invalid JSON: $e', status: res.statusCode, path: path);
      }
    }
    // erreurs HTTP
    throw ApiException(res.body.isNotEmpty ? res.body : 'HTTP ${res.statusCode}',
        status: res.statusCode, path: path);
  }

  void close() => _client.close();
}
