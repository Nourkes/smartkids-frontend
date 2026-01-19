// lib/services/presence_api.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/classe.dart';
import '../models/enfant.dart';
import 'api_service.dart' show ApiException;

class PresenceApi {
  final Duration _timeout = const Duration(seconds: 30);

  Map<String, String> get _headers => ApiConfig.headers;

  dynamic _handle(http.Response r) {
    final raw = r.bodyBytes.isEmpty ? '' : utf8.decode(r.bodyBytes);
    final data = raw.isEmpty ? null : jsonDecode(raw);
    if (r.statusCode >= 200 && r.statusCode < 300) return data;
    throw ApiException(
      (data is Map && data['message'] is String) ? data['message'] : 'Erreur API',
      statusCode: r.statusCode,
      errors: data is Map ? (data['errors'] as Map?)?.cast<String, dynamic>() : null,
    );
  }

  Future<List<Classe>> mesClasses() async {
    final uri = Uri.parse(
      ApiConfig.baseUrl.endsWith('/api')
          ? '${ApiConfig.baseUrl}/educateur/classes'
          : '${ApiConfig.baseUrl}/api/educateur/classes',
    );

    final res = await http.get(uri, headers: ApiConfig.headers);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('HTTP ${res.statusCode}: ${res.body}');
    }

    final body = res.body.isEmpty ? null : jsonDecode(res.body);
    final List dataList = body is Map && body['data'] is List
        ? body['data']
        : (body is List ? body : <dynamic>[]);

    return dataList
        .whereType<Map>()
        .map((e) => Classe.fromJson(e.cast<String, dynamic>()))
        .toList();
  }



  Future<List<Enfant>> enfantsDeClasse(int classeId) async {
    // Construit les bons chemins selon que baseUrl se termine par /api ou non
    final base = ApiConfig.baseUrl;
    final newPath = base.endsWith('/api')
        ? '/educateur/classes/$classeId/presences'
        : '/api/educateur/classes/$classeId/presences';
    final oldPath = base.endsWith('/api')
        ? '/educateur/classe/$classeId/enfants'
        : '/api/educateur/classe/$classeId/enfants';

    // Helper de parsing tolérant
    List<Map<String, dynamic>> _extractEnfants(dynamic r) {
      List _asList(dynamic v) => (v is List) ? v : const [];
      List<Map<String, dynamic>> _cast(List l) =>
          l.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

      if (r is List) return _cast(r);
      if (r is Map) {
        // niveaux possibles: data, enfants, children, eleves, items
        const keys = ['data', 'enfants', 'children', 'eleves', 'items'];
        for (final k in keys) {
          final v = r[k];
          if (v is List) return _cast(v);
          if (v is Map) {
            for (final k2 in keys) {
              final v2 = v[k2];
              if (v2 is List) return _cast(v2);
            }
          }
        }
      }
      return const [];
    }

    try {
      // Nouvelle route
      final res = await http
          .get(Uri.parse('$base$newPath'), headers: ApiConfig.headers)
          .timeout(_timeout);
      final data = _handle(res); // doit lever ApiException si non-2xx
      final list = _extractEnfants(data);
      return list.map((e) => Enfant.fromJson(e)).toList();
    } on ApiException {
      // Fallback ancienne route
      final res = await http
          .get(Uri.parse('$base$oldPath'), headers: ApiConfig.headers)
          .timeout(_timeout);
      final data = _handle(res);
      final list = _extractEnfants(data);
      return list.map((e) => Enfant.fromJson(e)).toList();
    }
  }


  Future<void> publier({
    required int classeId,
    required DateTime date,
    required List<Map<String, dynamic>> presences,
  }) async {
    String iso(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final body = {    'date_presence': iso(date)   // ✅ nom exact attendu
    , 'presences': presences};
    final uri = Uri.parse('${ApiConfig.baseUrl}/educateur/classes/$classeId/presences');
    final res = await http
        .post(uri, headers: _headers, body: jsonEncode(body))
        .timeout(_timeout);
    _handle(res);
  }
}
