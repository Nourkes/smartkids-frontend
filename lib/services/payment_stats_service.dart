// lib/services/payment_stats_service.dart
import '../config/api_config.dart';
import 'api_client.dart';

class RevenuePoint {
  final String label;
  final double enrollment;
  final double activity;
  double get total => enrollment + activity;

  RevenuePoint({required this.label, required this.enrollment, required this.activity});

  factory RevenuePoint.fromJson(Map<String, dynamic> j) => RevenuePoint(
    label: (j['label'] ?? '').toString(),
    enrollment: (j['enrollment'] ?? 0).toDouble(),
    activity:   (j['activity']   ?? 0).toDouble(),
  );
}

class PaymentStatsService {
  final ApiClient api;
  PaymentStatsService(this.api);

  // Si baseUrl finit déjà par /api, on n’ajoute pas /api une seconde fois.
  String get _prefix => ApiConfig.baseUrl.trim().endsWith('/api') ? '' : 'api/';
  String get _seriesPath => '${_prefix}statistics/payments/revenue-series';

  Future<List<RevenuePoint>> fetchRevenueMonthly(int year) async {
    final json = await api.getJson(_seriesPath, query: {
      'period': 'monthly', 'year': '$year',
    });
    final list = _extractPoints(json);
    return list.map(RevenuePoint.fromJson).toList();
  }

  Future<List<RevenuePoint>> fetchRevenueYearly(int fromYear, int toYear) async {
    final json = await api.getJson(_seriesPath, query: {
      'period': 'yearly', 'from': '$fromYear', 'to': '$toYear',
    });
    final list = _extractPoints(json);
    return list.map(RevenuePoint.fromJson).toList();
  }

  List<Map<String, dynamic>> _extractPoints(Map<String, dynamic> json) {
    final raw = json['points'] ?? json['data'] ?? json;
    if (raw is List) {
      return raw.map((e) => (e as Map).cast<String, dynamic>()).toList();
    }
    return const <Map<String, dynamic>>[];
  }
}
