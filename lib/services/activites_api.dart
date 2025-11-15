import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/activite.dart';
import '../models/paginated_response.dart';
import 'api_service.dart' show ApiException; // on réutilise l'exception

class ActivitesApi {
  static const Duration _timeout = Duration(seconds: 30);

  /* ---------------- HTTP helpers (propres au module) ---------------- */

  static Future<dynamic> _get(String endpoint, {Map<String, String>? query}) async {
    try {
      final base = Uri.parse('${ApiConfig.baseUrl}$endpoint');
      final uri = query == null ? base : base.replace(queryParameters: query);
      final res = await http.get(uri, headers: ApiConfig.headers).timeout(_timeout);
      return _handleResponse(res);
    } on SocketException {
      throw ApiException('Pas de connexion internet');
    } catch (e) {
      throw ApiException('Erreur réseau: $e');
    }
  }

  static Future<dynamic> _post(String endpoint, Map<String, dynamic> body) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}$endpoint');
      final res = await http
          .post(uri, headers: ApiConfig.headers, body: jsonEncode(body))
          .timeout(_timeout);
      return _handleResponse(res);
    } on SocketException {
      throw ApiException('Pas de connexion internet');
    } catch (e) {
      throw ApiException('Erreur réseau: $e');
    }
  }

  static Future<dynamic> _put(String endpoint, Map<String, dynamic> body) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}$endpoint');
      final res = await http
          .put(uri, headers: ApiConfig.headers, body: jsonEncode(body))
          .timeout(_timeout);
      return _handleResponse(res);
    } on SocketException {
      throw ApiException('Pas de connexion internet');
    } catch (e) {
      throw ApiException('Erreur réseau: $e');
    }
  }

  static Future<dynamic> _patch(String endpoint, Map<String, dynamic> body) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}$endpoint');
      final res = await http
          .patch(uri, headers: ApiConfig.headers, body: jsonEncode(body))
          .timeout(_timeout);
      return _handleResponse(res);
    } on SocketException {
      throw ApiException('Pas de connexion internet');
    } catch (e) {
      throw ApiException('Erreur réseau: $e');
    }
  }

  static Future<dynamic> _delete(String endpoint) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}$endpoint');
      final res = await http.delete(uri, headers: ApiConfig.headers).timeout(_timeout);
      return _handleResponse(res);
    } on SocketException {
      throw ApiException('Pas de connexion internet');
    } catch (e) {
      throw ApiException('Erreur réseau: $e');
    }
  }

  static dynamic _handleResponse(http.Response r) {
    final raw = r.bodyBytes.isEmpty ? '' : utf8.decode(r.bodyBytes);
    final dynamic data = raw.isNotEmpty ? jsonDecode(raw) : null;

    switch (r.statusCode) {
      case 200:
      case 201:
      case 204:
        return data;
      case 400:
        throw ApiException(
          data is Map ? (data['message'] ?? 'Requête invalide') : 'Requête invalide',
          statusCode: 400,
          errors: data is Map ? data['errors'] : null,
        );
      case 401:
        throw ApiException('Non authentifié', statusCode: 401);
      case 403:
        throw ApiException('Accès interdit', statusCode: 403);
      case 404:
        throw ApiException('Ressource introuvable', statusCode: 404);
      case 422:
        throw ApiException(
          data is Map ? (data['message'] ?? 'Erreur de validation') : 'Erreur de validation',
          statusCode: 422,
          errors: data is Map ? data['errors'] : null,
        );
      case 500:
        throw ApiException('Erreur serveur', statusCode: 500);
      default:
        throw ApiException(
          data is Map ? (data['message'] ?? 'Erreur inconnue') : 'Erreur inconnue',
          statusCode: r.statusCode,
        );
    }
  }

  /* ---------------------- Utils parsing ---------------------- */

  static List<Map<String, dynamic>> _extractList(dynamic res) {
    if (res is List) {
      return res.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    if (res is Map) {
      final d = res['data'];
      if (d is List) {
        return d.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      if (d is Map && d['data'] is List) {
        return (d['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    }
    return const [];
  }

  /* ------------------------- Public API ------------------------- */

  /// Liste d’activités pour l’utilisateur courant.
  /// scope:
  ///  - 'admin' -> /admin/activites
  ///  - 'educateur' -> /educateur/activites
  ///  - 'parent' -> /parent/activites/disponibles
  ///  - 'auto' (défaut) -> essaie dans cet ordre parent -> educateur -> admin
  static Future<List<Activite>> list({
    String scope = 'auto',
    Map<String, String>? query,
  }) async {
    Future<List<Activite>> _from(String path) async {
      final res = await _get(path, query: query);
      final list = _extractList(res);
      return list.map((e) => Activite.fromJson(e)).toList();
    }

    switch (scope) {
      case 'admin':
        return _from('/admin/activites');
      case 'educateur':
        return _from('/educateur/activites');
      case 'parent':
        return _from('/parent/activites/disponibles');
      default:
        for (final path in const [
          '/parent/activites/disponibles',
          '/educateur/activites',
          '/admin/activites',
        ]) {
          try {
            return await _from(path);
          } on ApiException catch (e) {
            if (e.statusCode == 401 || e.statusCode == 403 || e.statusCode == 404) continue;
            rethrow;
          }
        }
        throw ApiException('Aucune route "activités" accessible avec ce compte.', statusCode: 403);
    }
  }

  /// Liste paginée (admin)
  static Future<PaginatedResponse<Activite>> fetchPaginated({
    int page = 1,
    int perPage = 20,
    String? search,
    String? type,
    String? date,
  }) async {
    final q = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (type != null && type.trim().isNotEmpty) 'type': type.trim(),
      if (date != null && date.trim().isNotEmpty) 'date': date.trim(),
    };
    final res = await _get('/admin/activites', query: q);
    return PaginatedResponse.fromAny<Activite>(res, (j) => Activite.fromJson(j));
  }

  static Future<List<String>> types() async {
    final res = await _get('/admin/activites/types');
    final dynamic body = res;

    final list = (body is Map && body['data'] is List)
        ? body['data'] as List
        : (body is List ? body : <dynamic>[]);

    final out = <String>{};
    for (final e in list) {
      if (e is String) {
        final s = e.trim();
        if (s.isNotEmpty) out.add(s);
      } else if (e is Map) {
        final v = (e['value'] ?? e['key'] ?? e['slug'] ?? e['name'] ?? e['label'])
            ?.toString()
            .trim();
        if (v != null && v.isNotEmpty) out.add(v);
      }
    }
    return out.toList()..sort();
  }

  static Future<Activite> get(int id) async {
    final res = await _get('/admin/activites/$id');
    final map = (res is Map && res['data'] != null) ? res['data'] : res;
    return Activite.fromJson(Map<String, dynamic>.from(map as Map));
  }

  static Future<Map<String, dynamic>> create(
      Map<String, dynamic> payload, {
        File? image,
      }) async {
    if (image == null) {
      final res = await _post('/admin/activites', payload);
      return (res as Map).cast<String, dynamic>();
    }

    final uri = Uri.parse('${ApiConfig.baseUrl}/admin/activites');
    final req = http.MultipartRequest('POST', uri);

    final headers = Map<String, String>.from(ApiConfig.headers);
    headers.removeWhere((k, _) => k.toLowerCase() == 'content-type');
    req.headers.addAll(headers);

    void add(String k, dynamic v) {
      if (v == null) return;
      req.fields[k] = v is String ? v : v.toString();
    }

    add('nom', payload['nom']);
    add('description', payload['description']);
    add('type', payload['type']);
    add('date_activite', payload['date_activite']);
    add('heure_debut', payload['heure_debut']);
    add('heure_fin', payload['heure_fin']);
    if (payload['prix'] != null) add('prix', payload['prix']);
    if (payload['note'] != null) add('note', payload['note']);

    final ids = payload['educateur_ids'];
    if (ids is List) {
      for (var i = 0; i < ids.length; i++) {
        final id = ids[i];
        if (id == null) continue;
        req.fields['educateur_ids[$i]'] = id.toString();
      }
    }

    req.files.add(await http.MultipartFile.fromPath('image', image.path));

    final streamed = await req.send().timeout(_timeout);
    final res = await http.Response.fromStream(streamed);
    final data = _handleResponse(res);
    return (data as Map).cast<String, dynamic>();
  }

  static Future<Activite> update(
      int id,
      Map<String, dynamic> payload, {
        File? image,
        bool usePatch = false,
      }) async {
    if (image == null) {
      final res = usePatch
          ? await _patch('/admin/activites/$id', payload)
          : await _put('/admin/activites/$id', payload);
      final map = (res is Map && res['data'] != null) ? res['data'] : res;
      return Activite.fromJson(Map<String, dynamic>.from(map as Map));
    }

    final uri = Uri.parse('${ApiConfig.baseUrl}/admin/activites/$id');
    final req = http.MultipartRequest('POST', uri);

    final headers = Map<String, String>.from(ApiConfig.headers);
    headers.removeWhere((k, _) => k.toLowerCase() == 'content-type');
    req.headers.addAll(headers);

    req.fields['_method'] = usePatch ? 'PATCH' : 'PUT';

    void add(String k, dynamic v) {
      if (v == null) return;
      req.fields[k] = v is String ? v : v.toString();
    }

    add('nom', payload['nom']);
    add('description', payload['description']);
    add('type', payload['type']);
    add('date_activite', payload['date_activite']);
    add('heure_debut', payload['heure_debut']);
    add('heure_fin', payload['heure_fin']);
    if (payload['prix'] != null) add('prix', payload['prix']);
    if (payload['note'] != null) add('note', payload['note']);

    final ids = payload['educateur_ids'];
    if (ids is List) {
      for (var i = 0; i < ids.length; i++) {
        final idv = ids[i];
        if (idv == null) continue;
        req.fields['educateur_ids[$i]'] = idv.toString();
      }
    }

    req.files.add(await http.MultipartFile.fromPath('image', image.path));

    final streamed = await req.send().timeout(_timeout);
    final res = await http.Response.fromStream(streamed);
    final data = _handleResponse(res);
    final map = (data is Map && data['data'] != null) ? data['data'] : data;
    return Activite.fromJson(Map<String, dynamic>.from(map as Map));
  }

  static Future<void> deleteActivite(int id) async {
    await _delete('/admin/activites/$id');
  }

  // alias pratique si tu veux appeler `delete`
  static Future<void> delete(int id) => deleteActivite(id);
}
