// lib/services/api_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/user.dart';
import '../models/classe.dart';
import '../models/enfant.dart';
import '../models/parent_model.dart';
import '../models/create_enfant_request.dart';
import '../models/educateur.dart';
import '../models/paginated_response.dart';
import '../models/menu.dart';

/// ====================== Exceptions ======================
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;

  ApiException(this.message, {this.statusCode, this.errors});

  @override
  String toString() {
    if (errors != null && errors!.isNotEmpty) {
      final out = <String>[];
      errors!.forEach((k, v) {
        if (v is List) {
          out.addAll(v.map((e) => e.toString()));
        } else {
          out.add(v.toString());
        }
      });
      return '$message\n${out.join('\n')}';
    }
    return message;
  }
}

/// ======================== Service ========================
class ApiService {
  static const Duration _timeout = Duration(seconds: 30);

  /* ------------------- HTTP bas-niveau ------------------- */

  static Future<dynamic> _get(String endpoint, {Map<String, String>? query}) async {
    try {
      final base = Uri.parse('${ApiConfig.baseUrl}$endpoint');
      final uri = query == null ? base : base.replace(queryParameters: query);
      final res = await http.get(uri, headers: ApiConfig.headers).timeout(_timeout);
      return _handleResponse(res);
    } on SocketException {
      throw ApiException('Pas de connexion internet');
    } on HttpException {
      throw ApiException('Erreur HTTP');
    } on HandshakeException {
      throw ApiException('Erreur TLS/Certificat');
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
    } on HttpException {
      throw ApiException('Erreur HTTP');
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
    } on HttpException {
      throw ApiException('Erreur HTTP');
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
    } on HttpException {
      throw ApiException('Erreur HTTP');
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
    } on HttpException {
      throw ApiException('Erreur HTTP');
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

  /* ------------------------ AUTH ------------------------ */

  static Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final data = await _post('/auth/login', {'email': email, 'password': password});
    final token = (data as Map)['token'];
    final userJson = data['user'];
    final msg = (data['message'] ?? 'Connexion réussie').toString();

    if (token is! String || userJson is! Map<String, dynamic>) {
      throw ApiException('Réponse login invalide');
    }

    final auth = AuthResponse(
      token: token,
      user: User.fromJson(userJson as Map<String, dynamic>),
      message: msg,
    );
    ApiConfig.setToken(auth.token);
    return auth;
  }

  static Future<void> logout() async {
    if (!ApiConfig.isLoggedIn) return;
    await _post('/auth/logout', {});
    ApiConfig.clearToken();
  }

  /* ------------------------ MENUS ------------------------ */

  /// Construit 'YYYY-MM-DD'
  static String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Enregistre (upsert) le menu d'un jour via `/admin/menus/day`.
  /// Si `ApiConfig.baseUrl` finit par `/api` → pas de préfixe '/api' dans l'endpoint.


  /// Récupère les menus sur une plage de dates (liste plate)


  /// Supprime un menu par id
  static Future<void> deleteMenu(int id) async {
    final base = ApiConfig.baseUrl.endsWith('/api')
        ? '/admin/menus'
        : '/api/admin/menus';
    await _delete('$base/$id');
  }

  /// Supprime tous les menus d'une semaine (lundi..dimanche)

  /* ----------------------- CLASSES ----------------------- */

  static Future<List<Classe>> getClasses() async {
    try {
      final data = await _get('/admin/classes');
      final List raw = (data is Map && data.containsKey('data')) ? data['data'] : (data as List);
      return raw.map((j) => Classe.fromJson((j as Map).cast<String, dynamic>())).toList();
    } on ApiException {
      final data2 = await _get('/educateur/classes');
      final List raw2 = (data2 is Map && data2.containsKey('data')) ? data2['data'] : (data2 as List);
      return raw2.map((j) => Classe.fromJson((j as Map).cast<String, dynamic>())).toList();
    }
  }

  /* ----------------------- ENFANTS ----------------------- */

  static Future<PaginatedResponse<Enfant>> getEnfants({
    int page = 1,
    int perPage = 15,
    String? search,
    bool withParents = true,
    bool withClasse = true,
    bool paginate = true,
  }) async {
    final q = <String, String>{};
    if (paginate) {
      q['page'] = '$page';
      q['per_page'] = '$perPage';
    } else {
      q['paginate'] = 'false';
    }
    if (search != null && search.trim().isNotEmpty) q['search'] = search.trim();
    if (withParents) q['with_parents'] = 'true';
    if (withClasse) q['with_classe'] = 'true';

    final res = await _get('/admin/enfants', query: q);
    return PaginatedResponse.fromAny<Enfant>(res, (j) => Enfant.fromJson(j));
  }

  static Future<List<Enfant>> getEnfantsSimple() async {
    final res = await _get('/admin/enfants', query: {'paginate': 'false'});
    final List list = res is Map && res.containsKey('data') ? res['data'] : (res as List);
    return list.map((j) => Enfant.fromJson((j as Map).cast<String, dynamic>())).toList();
  }

  static Future<Enfant> getEnfant(int id) async {
    final data = await _get('/admin/enfants/$id');
    final map = data is Map && data.containsKey('data') ? data['data'] : data;
    return Enfant.fromJson((map as Map).cast<String, dynamic>());
  }

  static Future<Enfant> createEnfantWithExistingParent(CreateEnfantRequest req) async {
    if (!req.isExistingParent) throw ApiException('Requête invalide : parent existant attendu');
    final data = await _post('/admin/enfants', req.toExistingParentJson());
    final map = (data is Map && data['data'] != null) ? data['data'] : (data['enfant'] ?? data);
    return Enfant.fromJson((map as Map).cast<String, dynamic>());
  }

  static Future<(Enfant, ParentModel, String)> createEnfantWithNewParent(
      CreateEnfantRequest req,
      ) async {
    if (!req.isNewParent) throw ApiException('Requête invalide : nouveau parent attendu');
    final data = await _post('/admin/enfants/with-parent', req.toNewParentJson());
    final enfant = Enfant.fromJson((data['enfant'] as Map).cast<String, dynamic>());
    final parent = ParentModel.fromJson((data['parent'] as Map).cast<String, dynamic>());
    final msg = (data['message'] ?? 'Création réussie').toString();
    return (enfant, parent, msg);
  }

  static Future<Enfant> updateEnfantFields(int id, Map<String, dynamic> body) async {
    final data = await _put('/admin/enfants/$id', body);
    final map = (data is Map && data['data'] != null) ? data['data'] : (data['enfant'] ?? data);
    return Enfant.fromJson((map as Map).cast<String, dynamic>());
  }

  static Future<void> deleteEnfant(int id) async {
    await _delete('/admin/enfants/$id');
  }

  /* ------------------------ PARENTS ------------------------ */

  static Future<List<ParentModel>> getParents() async {
    final data = await _get('/admin/parents');
    final List raw = (data is Map && data.containsKey('data')) ? data['data'] : (data as List);
    return raw.map((j) => ParentModel.fromJson((j as Map).cast<String, dynamic>())).toList();
  }

  static Future<ParentModel> getParent(int id) async {
    final data = await _get('/admin/parents/$id');
    final map = data is Map && data.containsKey('data') ? data['data'] : data;
    return ParentModel.fromJson((map as Map).cast<String, dynamic>());
  }

  static Future<ParentModel> createParent(ParentModel parent) async {
    final data = await _post('/admin/parents', parent.toCreateJson());
    final map = (data is Map && data['data'] != null) ? data['data'] : (data['parent'] ?? data);
    return ParentModel.fromJson((map as Map).cast<String, dynamic>());
  }

  static Future<ParentModel> updateParent(int id, ParentModel parent) async {
    final data = await _put('/admin/parents/$id', parent.toCreateJson());
    final map = (data is Map && data['data'] != null) ? data['data'] : (data['parent'] ?? data);
    return ParentModel.fromJson((map as Map).cast<String, dynamic>());
  }

  static Future<void> deleteParent(int id) async {
    await _delete('/admin/parents/$id');
  }

  static Future<Map<String, dynamic>> getParentStats() async {
    final data = await _get('/admin/parents/stats');
    return (data as Map).cast<String, dynamic>();
  }

  /* ------------------------ ACTIVITÉS ------------------------ */

  // Normalisation d'une liste renvoyée par l'API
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

  /* ------------------------ ÉDUCATEURS ------------------------ */

  static Future<Educateur> getEducateur(int id) async {
    final res = await _get('/admin/educateurs/$id');
    final map = (res is Map && res['data'] != null) ? res['data'] : res;
    return Educateur.fromJson(Map<String, dynamic>.from(map as Map));
  }

  static Future<Educateur> createEducateur(Map<String, dynamic> payload) async {
    final res = await _post('/admin/educateurs', payload);
    final map = (res is Map && res['data'] != null) ? res['data'] : res;
    return Educateur.fromJson(Map<String, dynamic>.from(map as Map));
  }

  static Future<Educateur> updateEducateur(int id, Map<String, dynamic> payload) async {
    final res = await _put('/admin/educateurs/$id', payload);
    final map = (res is Map && res['data'] != null) ? res['data'] : res;
    return Educateur.fromJson(Map<String, dynamic>.from(map as Map));
  }

  static Future<void> deleteEducateur(int id) async {
    await _delete('/admin/educateurs/$id');
  }

  static Future<PaginatedResponse<Educateur>> getEducateursPaginated({
    int page = 1,
    int perPage = 10,
    String? search,
  }) async {
    final q = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      'with_user': 'true',
    };
    final res = await _get('/admin/educateurs', query: q);
    return PaginatedResponse.fromAny<Educateur>(
      res,
          (j) => Educateur.fromJson(j),
    );
  }

  static Future<List<Educateur>> getEducateursSimple() async {
    final res = await _get('/admin/educateurs', query: {'paginate': 'false'});
    final list = _extractList(res);
    return list.map((e) => Educateur.fromJson(e)).toList();
  }

  static Future<List<Educateur>> getEducateurs({
    bool withClasses = true,
    bool withActivites = true,
  }) async {
    final q = <String, String>{'paginate': 'false'};
    if (withClasses) q['with_classes'] = 'true';
    if (withActivites) q['with_activites'] = 'true';

    final res = await _get('/admin/educateurs', query: {
      'paginate': 'false',
      'with_user': 'true',
    });
    final list = _extractList(res);
    return list.map((e) => Educateur.fromJson(e)).toList();
  }

  /* ------------------------ PRÉSENCE ------------------------ */

  static Future<List<Classe>> getClassesEducateur() async {
    final data = await _get('/educateur/classes');
    final List raw = (data is Map && data.containsKey('data')) ? data['data'] : (data as List);
    return raw.map((j) => Classe.fromJson((j as Map).cast<String, dynamic>())).toList();
  }

  static Future<List<Enfant>> getEnfantsClasse(int classeId) async {
    final data = await _get('/educateur/classe/$classeId/enfants');
    final List raw = (data is Map && data.containsKey('data')) ? data['data'] : (data as List);
    return raw.map((j) => Enfant.fromJson((j as Map).cast<String, dynamic>())).toList();
  }

  static Future<List<Enfant>> getEnfantsParent() async {
    final data = await _get('/parent/enfants');
    final List raw = (data is Map && data.containsKey('data')) ? data['data'] : (data as List);
    return raw.map((j) => Enfant.fromJson((j as Map).cast<String, dynamic>())).toList();
  }
}

/* ------------------------ AuthResponse ------------------------ */
class AuthResponse {
  final String token;
  final User user;
  final String message;

  AuthResponse({
    required this.token,
    required this.user,
    required this.message,
  });
}
