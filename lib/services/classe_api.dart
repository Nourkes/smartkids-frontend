import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/classe.dart';

class ClasseApi {
  Future<List<Classe>> fetchClassesByNiveau(int niveau) async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/admin/classes/niveau/$niveau'),
      headers: ApiConfig.headers,
    );

    if (res.statusCode != 200) {
      throw Exception(
        'Erreur chargement classes (status ${res.statusCode})',
      );
    }

    final decoded = jsonDecode(res.body);

    // ✅ Sécurité format
    if (decoded is! Map || decoded['data'] is! List) {
      throw Exception('Format réponse invalide');
    }

    return (decoded['data'] as List)
        .map((e) => Classe.fromJson(e))
        .toList();
  }
}
