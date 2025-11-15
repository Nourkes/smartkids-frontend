import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../services/api_service.dart'; // pour ApiException

class ParentActivitesApi {
  static const _timeout = Duration(seconds: 30);

  static Future<dynamic> _get(String path, {Map<String,String>? q}) async {
    final base = Uri.parse('${ApiConfig.baseUrl}$path');
    final uri = q == null ? base : base.replace(queryParameters: q);
    final r = await http.get(uri, headers: ApiConfig.headers).timeout(_timeout);
    return _handle(r);
  }

  static Future<dynamic> _post(String path, Map<String,dynamic> body) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final r = await http
        .post(uri, headers: ApiConfig.headers, body: jsonEncode(body))
        .timeout(_timeout);
    return _handle(r);
  }

  static Future<dynamic> _delete(String path) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final r = await http.delete(uri, headers: ApiConfig.headers).timeout(_timeout);
    return _handle(r);
  }

  static dynamic _handle(http.Response r) {
    final raw = r.bodyBytes.isEmpty ? '' : utf8.decode(r.bodyBytes);
    final data = raw.isEmpty ? null : jsonDecode(raw);
    if (r.statusCode >= 200 && r.statusCode < 300) return data;
    throw ApiException(
      data is Map && data['message'] is String ? data['message'] : 'Erreur API',
      statusCode: r.statusCode,
      errors: data is Map ? (data['errors'] as Map?)?.cast<String, dynamic>() : null,
    );
  }

  /// Liste des activités disponibles (parent)
  static Future<List<Map<String,dynamic>>> disponibles({
    String? type, String? search, String? dateMin, String? dateMax, int perPage = 20, int page = 1,
  }) async {
    final q = <String,String>{
      'per_page': '$perPage',
      'page': '$page',
      if (type != null && type.isNotEmpty) 'type': type,
      if (search != null && search.isNotEmpty) 'search': search,
      if (dateMin != null && dateMin.isNotEmpty) 'date_min': dateMin,
      if (dateMax != null && dateMax.isNotEmpty) 'date_max': dateMax,
    };
    final res = await _get('/parent/activites/disponibles', q: q);
    final list = (res is Map && res['data'] != null && res['data']['data'] is List)
        ? res['data']['data'] as List
        : (res is Map && res['data'] is List ? res['data'] as List : <dynamic>[]);
    return list.whereType<Map>().map((e) => Map<String,dynamic>.from(e)).toList();
  }

  /// Participer
  static Future<Map<String,dynamic>> participer({
    required int activiteId,
    required int enfantId,
    String? remarques,
    String? methodePaiement, // 'gratuit'|'cash'|'carte'|'en_ligne'
  }) async {
    final body = {
      'enfant_id': enfantId,
      if (remarques != null && remarques.trim().isNotEmpty) 'remarques': remarques.trim(),
      if (methodePaiement != null && methodePaiement.isNotEmpty) 'methode_paiement': methodePaiement,
    };
    final res = await _post('/parent/activites/$activiteId/participer', body);
    return (res as Map).cast<String,dynamic>();
  }

  /// Annuler (facultatif)
  static Future<void> annuler({
    required int activiteId,
    required int enfantId,
  }) async {
    await _delete('/parent/activites/$activiteId/participations/$enfantId');
  }
}
