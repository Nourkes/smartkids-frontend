// lib/services/global_stats_service.dart
import 'package:flutter/foundation.dart';
import 'api_client.dart';

class GlobalBasicStats {
  final int studentsTotal;
  final int teachersTotal;
  final int classesTotal;
  final DateTime lastUpdated;

  GlobalBasicStats({
    required this.studentsTotal,
    required this.teachersTotal,
    required this.classesTotal,
    required this.lastUpdated,
  });

  factory GlobalBasicStats.fromJson(Map<String, dynamic> j) => GlobalBasicStats(
    studentsTotal: j['students_total'] ?? 0,
    teachersTotal: j['teachers_total'] ?? 0,
    classesTotal: j['classes_total'] ?? 0,
    lastUpdated: DateTime.tryParse(j['last_updated'] ?? '') ?? DateTime.now(),
  );
}

class GlobalStatsService {
  final ApiClient api;
  GlobalBasicStats? _cache;
  DateTime? _cacheAt;
  final Duration cacheTtl;

  GlobalStatsService(this.api, {this.cacheTtl = const Duration(seconds: 30)});

  Future<GlobalBasicStats> fetchBasic() async {
    if (_cache != null &&
        _cacheAt != null &&
        DateTime.now().difference(_cacheAt!) < cacheTtl) {
      return _cache!;
    }
    final json = await api.getJson('/statistics/global/basic');
    final stats = GlobalBasicStats.fromJson(json);
    _cache = stats;
    _cacheAt = DateTime.now();
    return stats;
  }
}
