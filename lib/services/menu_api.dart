// lib/services/menu_api.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';        // baseUrl, headers, helpers
import '../models/menu.dart';              // Meal, DailyMenu, MenuEntry

class MenuApi {
  final http.Client _http;
  MenuApi(this._http);

  static const _timeout = Duration(seconds: 30);

  /* ------------ helpers ------------ */

  Uri _uri(String endpoint, [Map<String, String>? query]) {
    final base = Uri.parse('${ApiConfig.baseUrl}$endpoint');
    return query == null ? base : base.replace(queryParameters: query);
  }

  Map<String, String> _headers() => ApiConfig.headers;

  dynamic _decode(http.Response r) {
    final raw = r.bodyBytes.isEmpty ? '' : utf8.decode(r.bodyBytes);
    return raw.isEmpty ? null : json.decode(raw);
  }

  T _ok<T>(http.Response r, T Function(dynamic json) convert) {
    if (r.statusCode >= 200 && r.statusCode < 300) {
      final body = _decode(r);
      return convert(body);
    }
    throw Exception('HTTP ${r.statusCode}: ${r.body}');
  }

  String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Si ton baseUrl n’inclut pas déjà `/api`, on garde la compatibilité.
  String _adminPath(String p) =>
      ApiConfig.baseUrl.endsWith('/api') ? p : '/api$p';

  /* ------------ LECTURE (parents + public) ------------ */

  /// Menu de la semaine courante
  Future<Map<String, dynamic>> getCurrentWeekRaw() async {
    final res = await _http
        .get(_uri('/menus/weekly/current'), headers: _headers())
        .timeout(_timeout);
    return _ok<Map<String, dynamic>>(res, (j) => (j as Map).cast<String, dynamic>());
  }

  /// Menu d’une semaine précise (lundi passé en paramètre)
  Future<Map<String, dynamic>> getWeekByDateRaw(DateTime monday) async {
    final res = await _http
        .get(_uri('/menus/weekly/by-date', {'start': _iso(monday)}),
        headers: _headers())
        .timeout(_timeout);
    return _ok<Map<String, dynamic>>(res, (j) => (j as Map).cast<String, dynamic>());
  }

  /* ------------ ECRITURE / ADMIN (si tu en as besoin côté app) ------------ */

  /// Upsert du menu d’un jour
  Future<void> saveDailyMenu(DailyMenu menu) async {
    final endpoint = _adminPath('/admin/menus/day');
    final res = await _http
        .post(_uri(endpoint),
        headers: _headers(), body: jsonEncode(menu.toDailyPayload()))
        .timeout(_timeout);
    _ok(res, (_) => true);
  }

  /// Liste plate de menus sur une plage de dates
  Future<List<MenuEntry>> getMenusInRange(DateTime start, DateTime end) async {
    final endpoint = _adminPath('/admin/menus');
    final res = await _http
        .get(
      _uri(endpoint, {
        'date_start': _iso(start),
        'date_end': _iso(end),
        'paginate': 'false',
      }),
      headers: _headers(),
    )
        .timeout(_timeout);

    return _ok<List<MenuEntry>>(res, (j) {
      late final List data;
      if (j is List) {
        data = j;
      } else if (j is Map && j['data'] is List) {
        data = j['data'];
      } else {
        data = const [];
      }
      return data
          .map((e) => MenuEntry.fromJson(
        (e as Map).cast<String, dynamic>(),
      ))
          .toList();
    });
  }

  Future<void> deleteMenu(int id) async {
    final endpoint = _adminPath('/admin/menus/$id');
    final res = await _http
        .delete(_uri(endpoint), headers: _headers())
        .timeout(_timeout);
    _ok(res, (_) => true);
  }

  Future<void> deleteWeek(DateTime monday) async {
    final items = await getMenusInRange(monday, monday.add(const Duration(days: 6)));
    for (final m in items) {
      try {
        await deleteMenu(m.id);
      } catch (_) {/* continue */}
    }
  }
}
