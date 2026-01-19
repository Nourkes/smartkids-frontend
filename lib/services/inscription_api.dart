import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/inscription.dart';
import '../config/api_config.dart';

class InscriptionApi {
  final _client = http.Client();

  /// 🔹 Liste des inscriptions (ADMIN)
  Future<List<Inscription>> fetchInscriptions() async {
    final res = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/inscriptions'),
      headers: ApiConfig.headers,
    );

    if (res.statusCode != 200) {
      throw Exception(
        'Erreur ${res.statusCode} : ${res.body}',
      );
    }

    final data = jsonDecode(res.body);

    if (data is! Map || data['data'] is! List) {
      throw Exception('Format de réponse invalide');
    }

    return (data['data'] as List)
        .map((e) => Inscription.fromJson(e))
        .toList();
  }

  /// 🔹 Détail inscription
  Future<Inscription> getInscription(int id) async {
    final res = await _client.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/inscriptions/$id'),
      headers: ApiConfig.headers,
    );

    if (res.statusCode != 200) {
      throw Exception(
        'Erreur ${res.statusCode} : ${res.body}',
      );
    }

    return Inscription.fromJson(jsonDecode(res.body));
  }

  /// 🔹 Accepter inscription
  Future<void> accept(int id, int classeId) async {
    final res = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/admin/inscriptions/$id/accept'),
      headers: ApiConfig.headers,
      body: jsonEncode({'classe_id': classeId}),
    );

    if (res.statusCode != 200) {
      throw Exception(
        'Erreur accept (${res.statusCode}) : ${res.body}',
      );
    }
  }

  /// 🔹 Mettre en attente
  Future<void> wait(int id) async {
    final res = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/admin/inscriptions/$id/wait'),
      headers: ApiConfig.headers,
    );

    if (res.statusCode != 200) {
      throw Exception(
        'Erreur wait (${res.statusCode}) : ${res.body}',
      );
    }
  }

  /// 🔹 Refuser
  Future<void> reject(int id) async {
    final res = await _client.post(
      Uri.parse('${ApiConfig.baseUrl}/admin/inscriptions/$id/reject'),
      headers: ApiConfig.headers,
    );

    if (res.statusCode != 200) {
      throw Exception(
        'Erreur reject (${res.statusCode}) : ${res.body}',
      );
    }
  }
}
