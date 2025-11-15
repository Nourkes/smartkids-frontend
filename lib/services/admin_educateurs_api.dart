import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';              // baseUrl + headers
import '../models/educateur.dart';               // ton modèle Educateur
import 'api_service.dart';                       // ApiException (si tu l’as déjà)

class AdminEducateursApi {
  /// Liste paginée (search optionnel)
  static Future<Map<String, dynamic>> list({int page = 1, int perPage = 15, String? search}) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/admin/educateurs')
        .replace(queryParameters: {
      'page': '$page',
      'per_page': '$perPage',
      if (search != null && search.isNotEmpty) 'search': search,
    });
    final resp = await http.get(uri, headers: ApiConfig.headers);
    final body = _json(resp);

    if (resp.statusCode == 200) return body; // renvoie la pagination telle quelle
    throw ApiException(body['message'] ?? 'Erreur serveur (${resp.statusCode})');
  }

  /// Détail
  static Future<Educateur> show(int id) async {
    final resp = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/educateurs/$id'),
      headers: ApiConfig.headers,
    );
    final body = _json(resp);
    if (resp.statusCode == 200) {
      final data = (body['data'] ?? body) as Map<String, dynamic>;
      return Educateur.fromJson(data);
    }
    throw ApiException(body['message'] ?? 'Erreur serveur (${resp.statusCode})');
  }

  /// Création
  static Future<Educateur> create({
    required String name,
    required String email,
    String? diplome,
    String? dateEmbauche, // YYYY-MM-DD
    num? salaire,
  }) async {
    final resp = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/admin/educateurs'),
      headers: ApiConfig.headers,
      body: jsonEncode({
        'name': name,
        'email': email,
        'diplome': diplome,
        'date_embauche': dateEmbauche,
        'salaire': salaire,
      }),
    );
    final body = _json(resp);
    if (resp.statusCode == 201 || resp.statusCode == 200) {
      final data = (body['data'] ?? body) as Map<String, dynamic>;
      return Educateur.fromJson(data);
    }
    throw ApiException(body['message'] ?? 'Erreur serveur (${resp.statusCode})');
  }

  /// Mise à jour
  static Future<Educateur> update(
      int id, {
        String? name,
        String? email,
        String? diplome,
        String? dateEmbauche, // YYYY-MM-DD
        num? salaire,
      }) async {
    final resp = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/admin/educateurs/$id'),
      headers: ApiConfig.headers,
      body: jsonEncode({
        if (name != null) 'name': name,
        if (email != null) 'email': email,
        if (diplome != null) 'diplome': diplome,
        if (dateEmbauche != null) 'date_embauche': dateEmbauche,
        if (salaire != null) 'salaire': salaire,
      }),
    );
    final body = _json(resp);
    if (resp.statusCode == 200) {
      final data = (body['data'] ?? body) as Map<String, dynamic>;
      return Educateur.fromJson(data);
    }
    throw ApiException(body['message'] ?? 'Erreur serveur (${resp.statusCode})');
  }

  /// Suppression
  static Future<bool> destroy(int id) async {
    final resp = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/admin/educateurs/$id'),
      headers: ApiConfig.headers,
    );
    if (resp.statusCode == 200 || resp.statusCode == 204) return true;
    final body = _json(resp);
    throw ApiException(body['message'] ?? 'Erreur serveur (${resp.statusCode})');
  }

  // ------------ helpers ------------
  static Map<String, dynamic> _json(http.Response r) {
    try {
      return jsonDecode(r.body) as Map<String, dynamic>;
    } catch (_) {
      return {'message': 'Réponse invalide', 'raw': r.body};
    }
  }
}
