// lib/services/payment_stats_service.dart
import '../config/api_config.dart';
import '../models/payment_models.dart';
import 'api_client.dart';
class RevenueStatistics {
  final double totalRevenue;
  final double last7DaysRevenue;
  final double percentageChange;
  final String trend;
  RevenueStatistics({
    required this.totalRevenue,
    required this.last7DaysRevenue,
    required this.percentageChange,
    required this.trend,
  });
  factory RevenueStatistics.fromJson(Map<String, dynamic> j) {
    return RevenueStatistics(
      totalRevenue: (j['total_revenue'] as num?)?.toDouble() ?? 0.0,
      last7DaysRevenue: (j['last_7_days_revenue'] as num?)?.toDouble() ?? 0.0,
      percentageChange: (j['percentage_change'] as num?)?.toDouble() ?? 0.0,
      trend: (j['trend'] ?? 'up').toString(),
    );
  }
  bool get isIncreasing => trend == 'up';
  String get formattedTotalRevenue => money(totalRevenue);
  String get formattedPercentage => '${percentageChange.abs().toStringAsFixed(2)}%';
}
class ChildPaymentStatus {
  final int id;
  final String nomComplet;
  final String statutPaiement;
  final String statutClass;
  final String? datePaiement;
  final double totalPaye;
  final double totalEnAttente;
  ChildPaymentStatus({
    required this.id,
    required this.nomComplet,
    required this.statutPaiement,
    required this.statutClass,
    this.datePaiement,
    required this.totalPaye,
    required this.totalEnAttente,
  });
  factory ChildPaymentStatus.fromJson(Map<String, dynamic> j) {
    return ChildPaymentStatus(
      id: j['id'] as int,
      nomComplet: (j['nom_complet'] ?? '').toString(),
      statutPaiement: (j['statut_paiement'] ?? 'Non payé').toString(),
      statutClass: (j['statut_class'] ?? 'danger').toString(),
      datePaiement: j['date_paiement'] as String?,
      totalPaye: (j['total_paye'] as num?)?.toDouble() ?? 0.0,
      totalEnAttente: (j['total_en_attente'] as num?)?.toDouble() ?? 0.0,
    );
  }
  bool get isPaid => statutClass == 'success';
  bool get isPending => statutClass == 'warning';
  bool get isUnpaid => statutClass == 'danger';
}
class FinancialOverview {
  final RevenueStatistics revenue;
  final List<ChildPaymentStatus> childrenPayments;
  FinancialOverview({
    required this.revenue,
    required this.childrenPayments,
  });
  factory FinancialOverview.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;

    return FinancialOverview(
      revenue: RevenueStatistics.fromJson(data['revenue'] as Map<String, dynamic>),
      childrenPayments: (data['children_payments'] as List?)
          ?.map((item) => ChildPaymentStatus.fromJson(item as Map<String, dynamic>))
          .toList() ?? [],
    );
  }
  int get totalChildren => childrenPayments.length;
  int get paidChildren => childrenPayments.where((c) => c.isPaid).length;
  int get pendingChildren => childrenPayments.where((c) => c.isPending).length;
  int get unpaidChildren => childrenPayments.where((c) => c.isUnpaid).length;
}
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
  String get _overviewPath => '${_prefix}statistics/payments/financial-overview';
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
  Future<FinancialOverview> fetchFinancialOverview() async {
    final json = await api.getJson(_overviewPath);
    return FinancialOverview.fromJson(json);
  }
}
