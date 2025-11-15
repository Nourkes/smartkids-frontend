// lib/services/emploi_api.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/parent_model.dart' show EnfantSummary;
import '../models/emploi_template.dart' show EmploiSlot;

import '../config/api_config.dart';
import '../models/auth_response.dart';
import '../models/emploi_template.dart';
import 'api_client.dart';

class EmploiApi {
  EmploiApi(this._client);
  final ApiClient _client;

  Map<String, dynamic> _asMap(dynamic v) =>
      Map<String, dynamic>.from(v as Map);
  List<Map<String, dynamic>> _asListOfMap(dynamic v) =>
      (v as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  dynamic _unwrap(http.Response r) {
    final obj = jsonDecode(utf8.decode(r.bodyBytes));
    if (obj is Map && obj.containsKey('data')) return obj['data'];
    return obj;
  }

  dynamic _unwrapOk(http.Response r) {
    final obj = jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode >= 200 && r.statusCode < 300) {
      return (obj is Map && obj.containsKey('data')) ? obj['data'] : obj;
    }
    if (obj is Map && obj['message'] != null) {
      throw Exception(obj['message']);
    }
    throw Exception('HTTP ${r.statusCode}');
  }

  // ---------------- Auth ----------------
  Future<AuthResponse> login(String email, String password) async {
    final r = await _client.post('auth/login', {
      'email': email,
      'password': password,
    });
    final obj = jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode >= 200 && r.statusCode < 300) {
      ApiConfig.setToken((obj is Map ? obj['token'] : null) as String?);
      return AuthResponse.fromJson(_asMap(obj));
    }
    throw Exception((obj is Map ? obj['message'] : null) ?? 'Login failed');
  }

  // ------------- Batch generation (admin) -------------
  Future<List<Map<String, dynamic>>> generateAll({
    List<int>? classeIds,
    required String periodStart,
    required String periodEnd,
    required String effectiveFrom,
    bool publish = false,
  }) async {
    final body = <String, dynamic>{
      'period_start': periodStart,
      'period_end': periodEnd,
      'effective_from': effectiveFrom,
      'publish': publish,
    };
    if (classeIds != null && classeIds.isNotEmpty) {
      body['classe_ids'] = classeIds;
    }

    final r = await _client.post('admin/emplois/generate-all', body);
    final data = _unwrapOk(r);

    if (data is Map && data['templates'] is List) {
      return _asListOfMap(data['templates']);
    }
    if (data is List) return _asListOfMap(data);
    if (data is Map && data['data'] is List) return _asListOfMap(data['data']);
    throw Exception('Réponse inattendue du generate-all');
  }

  Future<void> publish(int templateId) async {
    final r =
    await _client.post('admin/emploi-templates/$templateId/publish', {});
    if (r.statusCode >= 200 && r.statusCode < 300) return;
    final obj = jsonDecode(utf8.decode(r.bodyBytes));
    throw Exception((obj is Map ? obj['message'] : null) ?? 'Publish error');
  }

  // ------------- Lecture: emploi de CLASSE -------------
  Future<EmploiTemplate> getActiveTemplateForClass(int classeId) async {
    final r = await _client.get('emplois/classe/$classeId/template-active');
    final data = _unwrapOk(r);
    return EmploiTemplate.fromJson(_asMap(data));
  }

  Future<EmploiTemplate> getTemplateById(int id) async {
    final r = await _client.get('admin/emploi-templates/$id');
    final data = _unwrapOk(r);
    return EmploiTemplate.fromJson(_asMap(data));
  }

  Future<EmploiTemplate> getMyActiveTemplate() async {
    final r = await _client.get('educateur/emplois/annee');
    final data = _unwrapOk(r);
    return EmploiTemplate.fromJson(_asMap(data));
  }

  // ------------- Educateur: emploi du jour -------------
  Future<List<EmploiSlot>> getMyDaySchedule({String? date}) async {
    final d = date ?? DateTime.now().toIso8601String().substring(0, 10);
    final r = await _client.get('educateur/emploi/jour?date=$d');

    final obj = jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode >= 200 && r.statusCode < 300) {
      // API peut renvoyer soit {success:true,data:{date,slots:[...]}} soit {date,slots:[...]}
      final data = (obj is Map && obj['data'] != null) ? obj['data'] : obj;
      final raw = (data is Map && data['slots'] is List) ? data['slots'] : [];
      return (raw as List)
          .where((e) => e is Map)
          .map((e) => EmploiSlot.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }

    throw Exception((obj is Map ? obj['message'] : null) ?? 'Fetch error');
  }


  // ---------------- Parents ----------------

  /// Liste des enfants du parent connecté
  Future<List<EnfantSummary>> getMyChildren() async {
    final r = await _client.get('parents/me/enfants');
    // ^^^ si ton endpoint renvoie directement la liste des enfants
    //    sinon adapte (ex: 'parent/enfants', 'me/enfants', etc.)

    final data = _unwrapOk(r);
    final list = (data is Map && data['enfants'] is List)
        ? data['enfants'] as List
        : (data as List? ?? const []);

    return list
        .map((e) => EnfantSummary.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Emploi DU JOUR pour une classe donnée (côté parent)
  Future<List<EmploiSlot>> getClassDaySchedule({
    required int classeId,
    required String date, // 'YYYY-MM-DD'
  }) async {
    // Choisis l’endpoint qui correspond à ton API :
    // - si tu as un /emplois/classe/{id}/jour
    // final r = await _client.get('emplois/classe/$classeId/jour?date=$date');

    // - OU si ton contrôleur renvoie {date, slots:[...]} :
    final r = await _client.get('classes/$classeId/emploi/jour?date=$date');

    final data = _unwrapOk(r);
    final slots = (data is Map && data['slots'] is List)
        ? data['slots'] as List
        : (data as List? ?? const []);

    return slots
        .map((e) => EmploiSlot.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }


}
