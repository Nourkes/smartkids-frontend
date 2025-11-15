import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/parent_child.dart';
import '../models/child_calendar.dart';
import '../models/calendar_day.dart';
class ParentPresenceApi {
  final http.Client _http;
  ParentPresenceApi({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  Map<String, String> get _headers => ApiConfig.headers;

  Uri _u(String p, [Map<String, String>? q]) {
    final base = Uri.parse(ApiConfig.baseUrl);
    final path = base.path.endsWith('/api') ? '${base.path}$p' : '${base.path}/api$p';
    final u = base.replace(path: path);
    return q == null ? u : u.replace(queryParameters: q);
  }

  dynamic _decode(http.Response r) {
    final raw = utf8.decode(r.bodyBytes);
    return raw.isEmpty ? null : jsonDecode(raw);
  }

  Never _throw(http.Response r) {
    final data = _decode(r);
    final msg = (data is Map && data['message'] is String) ? data['message'] : 'Erreur API';
    throw Exception('HTTP ${r.statusCode} ${r.request?.url.path} — $msg');
  }

  /// GET /api/parent/enfants
  Future<List<ParentChild>> myChildren() async {
    final res = await _http.get(_u('/parent/enfants'), headers: _headers);
    if (res.statusCode < 200 || res.statusCode >= 300) _throw(res);
    final data = _decode(res);
    final list = (data is Map && data['data'] is List) ? (data['data'] as List) : const [];
    return list
        .whereType<Map>()
        .map((m) => ParentChild.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  /// GET /api/parent/enfants/{id}/presences/calendrier?mois=YYYY-MM
  Future<ChildCalendar> childCalendar({
    required int enfantId,
    required String month, // "2025-02"
  }) async {
    final res = await _http.get(
      _u('/parent/enfants/$enfantId/presences/calendrier', {'mois': month}),
      headers: _headers,
    );
    if (res.statusCode < 200 || res.statusCode >= 300) _throw(res);
    final data = _decode(res);
    final d = (data as Map)['data'] as Map;
    return ChildCalendar.fromJson(Map<String, dynamic>.from(d));
  }
}

