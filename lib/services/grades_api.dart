// lib/services/grades_api.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class EduGradesApi {
  final http.Client _http;
  EduGradesApi(this._http);

  static const _timeout = Duration(seconds: 30);

  Uri _u(String p, [Map<String, String>? q]) {
    final base = Uri.parse('${ApiConfig.baseUrl}$p');
    return q == null ? base : base.replace(queryParameters: q);
  }

  // -------- utilitaire: formate un message d'erreur lisible --------
  String _extractError(http.Response r) {
    final urlPath = r.request?.url.path ?? '';
    final bodyStr = utf8.decode(r.bodyBytes);
    try {
      final obj = jsonDecode(bodyStr);
      if (obj is Map) {
        final msg = (obj['message'] ?? obj['error'] ?? '').toString();
        // Laravel validation errors: { errors: { field: ["msg1","msg2"] } }
        String details = '';
        final errors = obj['errors'];
        if (errors is Map) {
          details = (errors as Map).entries.map((e) {
            final k = e.key;
            final v = e.value is List ? (e.value as List).join(', ') : e.value.toString();
            return '$k: $v';
          }).join(' | ');
        }
        final joined = [msg, details].where((s) => s.isNotEmpty).join(' — ');
        return 'HTTP ${r.statusCode} $urlPath — ${joined.isEmpty ? bodyStr : joined}';
      }
    } catch (_) {
      // body non-JSON: on laisse tel quel
    }
    return 'HTTP ${r.statusCode} $urlPath — $bodyStr';
  }
  // ----------------------------------------------------------------

  Future<List<Map<String, dynamic>>> roster({
    required int classeId,
    int? matiereId,
    required int term,
    required String year,
  }) async {
    final res = await _http
        .get(
      _u('/educateur/grades/roster', {
        'classe_id': '$classeId',
        if (matiereId != null) 'matiere_id': '$matiereId',
        'term': '$term',
        'year': year,
      }),
      headers: ApiConfig.headers,
    )
        .timeout(_timeout);

    if (res.statusCode != 200) {
      throw Exception(_extractError(res));
    }

    final j = jsonDecode(utf8.decode(res.bodyBytes));
    final list = (j is Map && j['data'] is Map && j['data']['students'] is List)
        ? j['data']['students'] as List
        : const [];
    return list.cast<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> bulkSave({
    required int classeId,
    int? matiereId,
    required int term,
    required String year,
    required List<Map<String, dynamic>> grades, // [{enfant_id, grade}]
    Map<String, String>? remarks,
  }) async {
    final body = {
      'classe_id': classeId,
      if (matiereId != null) 'matiere_id': matiereId,
      'term': term,
      'year': year,
      'grades': grades,
      if (remarks != null && remarks.isNotEmpty) 'remarks': remarks,
    };

    final res = await _http
        .post(
      _u('/educateur/grades/bulk'),
      headers: ApiConfig.headers,
      body: jsonEncode(body),
    )
        .timeout(_timeout);

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(_extractError(res));
    }
  }
}
