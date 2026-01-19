import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:table_calendar/table_calendar.dart'; // si pas déjà
import '../../widgets/activities_calendar.dart';
import '../../services/api_client.dart';
import '../../services/global_stats_service.dart';
import '../../services/payment_stats_service.dart';
import '../../widgets/admin_top_bar.dart';
const Color kLavender = Color(0xFFA19AD3);
const Color kLavenderBg = Color(0xFFF1EEFB);
const Color kCardBg = Colors.white;
const Color kShadow = Color(0x12000000);
const Color kPink = Color(0xFFFF8383);        // 🎯 couleur principale
const Color kPinkBg = Color(0xFFFFE5E5);
const Color kMint = Color(0xFFA1D6CB);

class GlobalStatPage extends StatefulWidget {
  const GlobalStatPage({super.key});
  static const route = '/admin/global-stats';

  @override
  State<GlobalStatPage> createState() => _GlobalStatPageState();
}

class _GlobalStatPageState extends State<GlobalStatPage> {
  late final ApiClient _api;
  late final GlobalStatsService _globalSvc;
  late final PaymentStatsService _paySvc;

  late Future<GlobalBasicStats> _futureGlobal;
  late Future<List<RevenuePoint>> _futureSeries;

  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month - 1; // 0..11
  bool _showMonthly = true;

  static const List<String> _kMonths = [
    'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'
  ];

  @override
  void initState() {
    super.initState();
    _api = ApiClient();
    _globalSvc = GlobalStatsService(_api);
    _paySvc = PaymentStatsService(_api);

    _futureGlobal = _globalSvc.fetchBasic();
    _futureSeries = _paySvc.fetchRevenueMonthly(_selectedYear);
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _reloadMonthly() async {
    setState(() => _futureSeries = _paySvc.fetchRevenueMonthly(_selectedYear));
    await _futureSeries;
  }

  Future<void> _reloadYearly() async {
    final now = DateTime.now().year;
    setState(() => _futureSeries = _paySvc.fetchRevenueYearly(now - 3, now));
    await _futureSeries;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AdminTopBar(
        title: 'Statistiques Globale',
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [

            // ================= KPIs =================
            FutureBuilder<GlobalBasicStats>(
              future: _futureGlobal,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ));
                }
                if (snap.hasError) {
                  return _Error(
                    message: 'Erreur KPI: ${snap.error}',
                    onRetry: () =>
                        setState(() => _futureGlobal = _globalSvc.fetchBasic()),
                  );
                }
                final s = snap.data!;
                return Row(
                  children: [
                    Expanded(
                      child: _verticalKpi(
                        title: 'Total élèves',
                        value: s.studentsTotal.toString(),
                        color: kPink, // 🩷
                        icon: Icons.school_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),

                    Expanded(
                      child: _verticalKpi(
                        title: 'Total enseignants',
                        value: s.teachersTotal.toString(),
                        color: kLavender, // 💜
                        icon: Icons.person_outline,
                      ),
                    ),
                    const SizedBox(width: 12),

                    Expanded(
                      child: _verticalKpi(
                        title: 'Total classes',
                        value: s.classesTotal.toString(),
                        color: const Color(0xFFA1D6CB), // 🌿 mint
                        icon: Icons.check_box_outlined,
                      ),
                    ),
                  ],
                );



              },
            ),

            const SizedBox(height: 28),

            // ================= CALENDAR =================
            ActivitiesCalendar(
              fetchMonth: (int year, int month) async {
                final dynamic res = await _api.getJson(
                  '/admin/activites',
                  query: {'page': '1', 'per_page': '500'},
                );

                List<dynamic> rawList = [];
                if (res is List) {
                  rawList = res;
                } else if (res is Map<String, dynamic>) {
                  final d = res['data'];
                  if (d is List) rawList = d;
                  if (d is Map && d['data'] is List) rawList = d['data'];
                }

                final Map<String, dynamic> days = {};

                for (final e in rawList) {
                  if (e is! Map) continue;
                  final String? rawDate =
                  (e['date_activite'] ?? e['date'])?.toString();
                  if (rawDate == null) continue;

                  DateTime? d;
                  try {
                    d = DateTime.parse(rawDate.substring(0, 10));
                  } catch (_) {}
                  if (d == null || d.year != year || d.month != month) continue;

                  final key =
                      '${d.year.toString().padLeft(4, '0')}-'
                      '${d.month.toString().padLeft(2, '0')}-'
                      '${d.day.toString().padLeft(2, '0')}';

                  days.putIfAbsent(key, () => {
                    'total': 0,
                    'by_type': <String, int>{},
                    'items': <Map<String, dynamic>>[],
                  });

                  final entry = days[key];
                  entry['total']++;

                  final type = (e['type'] ?? 'autre').toString();
                  entry['by_type'][type] =
                      (entry['by_type'][type] ?? 0) + 1;

                  entry['items'].add({
                    'nom': e['nom'],
                    'type': type,
                    'start': e['time'] ?? e['start'],
                    'end': e['end'],
                    'prix': e['prix'],
                  });
                }

                return {
                  'success': true,
                  'data': {'days': days},
                };
              },
            ),

            const SizedBox(height: 32),

            // ================= CHOICESHIP (DÉPLACÉS ICI) =================
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Mensuel'),
                  selected: _showMonthly,
                  selectedColor: kPinkBg,
                  backgroundColor: Colors.white,
                  shape: StadiumBorder(
                    side: BorderSide(color: kPink.withOpacity(.4)),
                  ),
                  labelStyle: TextStyle(
                    color: _showMonthly ? kPink : Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (v) async {
                    if (!v) return;
                    setState(() => _showMonthly = true);
                    await _reloadMonthly();
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Annuel'),
                  selected: !_showMonthly,
                  selectedColor: kPinkBg,
                  backgroundColor: Colors.white,
                  shape: StadiumBorder(
                    side: BorderSide(color: kPink.withOpacity(.4)),
                  ),
                  labelStyle: TextStyle(
                    color: !_showMonthly ? kPink : Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (v) async {
                    if (!v) return;
                    setState(() => _showMonthly = false);
                    await _reloadYearly();
                  },
                ),
                const Spacer(),
                if (_showMonthly)
                  DropdownButton<int>(
                    value: _selectedYear,
                    items: List.generate(5, (i) => DateTime.now().year - i)
                        .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
                        .toList(),
                    onChanged: (y) {
                      if (y == null) return;
                      setState(() => _selectedYear = y);
                      _reloadMonthly();
                    },
                  ),
              ],
            ),

            const SizedBox(height: 16),

            // ================= CHART =================
            FutureBuilder<List<RevenuePoint>>(
              future: _futureSeries,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return _Error(
                    message: 'Erreur revenus: ${snap.error}',
                    onRetry: () =>
                    _showMonthly ? _reloadMonthly() : _reloadYearly(),
                  );
                }

                final pts = snap.data ?? [];
                if (pts.isEmpty) {
                  return _EmptyChart(
                    label: _showMonthly
                        ? 'Aucune donnée pour $_selectedYear'
                        : 'Aucune donnée sur la période',
                  );
                }

                if (_showMonthly) {
                  final hasData =
                      pts[_selectedMonth].enrollment +
                          pts[_selectedMonth].activity >
                          0;
                  final focus = hasData
                      ? _selectedMonth
                      : (_lastNonZeroIndex(pts) ?? _selectedMonth);

                  return _RevenueBreakdownCardMonthly(
                    year: _selectedYear,
                    months: _kMonths,
                    selectedMonth: _selectedMonth,
                    onSelectMonth: (m) =>
                        setState(() => _selectedMonth = m),
                    onSelectYear: (y) async {
                      setState(() => _selectedYear = y);
                      await _reloadMonthly();
                    },
                    points: pts,
                    focusIndex: focus,
                  );
                }

                return _RevenueBreakdownCardYearly(points: pts);
              },
            ),
          ],
        ),
      ),
    );
  }


  int? _lastNonZeroIndex(List<RevenuePoint> pts) {
    for (int i = pts.length - 1; i >= 0; i--) {
      if ((pts[i].enrollment + pts[i].activity) > 0) return i;
    }
    return null;
  }

  Widget _verticalKpi({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return AspectRatio(
      aspectRatio: 2.8 / 4, // 🔧 plus haut → plus d’overflow
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.18),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color, width: 1.4),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12000000),
              blurRadius: 10,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ===== Icône =====
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 22, color: color),
            ),

            const SizedBox(height: 12),

            // ===== Titre =====
            Text(
              title,
              maxLines: 2, // 🔥 autorise 2 lignes
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
                fontWeight: FontWeight.w500,
                height: 1.3,
              ),
            ),

            const Spacer(),

            // ===== Valeur =====
            Text(
              value,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }



}

/// ================== CARTE MENSUELLE ==================
class _RevenueBreakdownCardMonthly extends StatelessWidget {
  final int year;
  final List<String> months;
  final int selectedMonth;
  final ValueChanged<int> onSelectMonth;
  final ValueChanged<int> onSelectYear;
  final List<RevenuePoint> points;
  final int focusIndex;

  const _RevenueBreakdownCardMonthly({
    required this.year,
    required this.months,
    required this.selectedMonth,
    required this.onSelectMonth,
    required this.onSelectYear,
    required this.points,
    required this.focusIndex,
  });

  @override
  Widget build(BuildContext context) {
    BoxDecoration pill() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE7E7ED)),
    );

    final monthPicker = DropdownButtonHideUnderline(
      child: DropdownButton<int>(
        value: selectedMonth,
        isDense: true,
        style: const TextStyle(fontSize: 13, color: Colors.black87),
        items: List.generate(12, (i) {
          final label = (i == DateTime.now().month - 1) ? 'Mois' : months[i];
          return DropdownMenuItem<int>(value: i, child: Text(label));
        }),
        onChanged: (v) => v == null ? null : onSelectMonth(v),
      ),
    );

    final yearPicker = DropdownButtonHideUnderline(
      child: DropdownButton<int>(
        value: year,
        isDense: true,
        style: const TextStyle(fontSize: 13, color: Colors.black87),
        items: List.generate(5, (i) => DateTime.now().year - i)
            .map((y) => DropdownMenuItem<int>(value: y, child: Text('$y')))
            .toList(),
        onChanged: (v) => v == null ? null : onSelectYear(v),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: LayoutBuilder(
        builder: (_, c) {
          final w = c.maxWidth;
          final donutSize = w < 360 ? 140.0 : w < 480 ? 180.0 : w < 640 ? 210.0 : 240.0;

          return Column(
            children: [
              // Wrap => pas d'overflow
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text(
                    'Revenue Breakdown',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),

                  // Mois
                  Container(
                    decoration: pill(),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: monthPicker,
                  ),

                  const SizedBox(width: 8),

                  // Année
                  Container(
                    decoration: pill(),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: yearPicker,
                  ),
                ],
              ),

              const SizedBox(height: 12),

              _RevenueDonutChart(
                points: points,
                isMonthly: true,
                focusIndex: focusIndex,
                donutSize: donutSize,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// ================== CARTE ANNUELLE ==================
class _RevenueBreakdownCardYearly extends StatelessWidget {
  final List<RevenuePoint> points;

  const _RevenueBreakdownCardYearly({required this.points});

  @override
  Widget build(BuildContext context) {
    double enroll = 0, act = 0;
    for (final p in points) {
      enroll += p.enrollment.toDouble();
      act += p.activity.toDouble();
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: LayoutBuilder(
        builder: (_, c) {
          final w = c.maxWidth;
          final donutSize = w < 360 ? 140.0 : w < 480 ? 180.0 : w < 640 ? 210.0 : 240.0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Revenue Breakdown (Annuel)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              _RevenueDonutChart(
                points: [
                  RevenuePoint(label: 'Year', enrollment: enroll, activity: act),
                ],
                isMonthly: false,
                donutSize: donutSize,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// ================== Donut + Légende droite ==================
class _RevenueDonutChart extends StatelessWidget {
  final List<RevenuePoint> points;
  final bool isMonthly;
  final int? focusIndex;
  final double donutSize;

  const _RevenueDonutChart({
    required this.points,
    required this.isMonthly,
    this.focusIndex,
    this.donutSize = 200,
  });

  @override
  Widget build(BuildContext context) {
    const colorEnroll = Color(0xFFA1D6CB); // lavender
    const colorAct    = Color(0xFFFF8383); // jaune doux / activité


    double enroll = 0.0, act = 0.0;
    if (points.isNotEmpty) {
      if (isMonthly) {
        final safeIdx = (focusIndex ?? (DateTime.now().month - 1)).clamp(0, points.length - 1);
        enroll = points[safeIdx].enrollment.toDouble();
        act    = points[safeIdx].activity.toDouble();
      } else {
        for (final p in points) {
          enroll += p.enrollment.toDouble();
          act    += p.activity.toDouble();
        }
      }
    }

    final total = enroll + act;
    if (isMonthly && total == 0.0) {
      return const _EmptyChart(label: 'Aucune donnée pour ce mois');
    }

    final pctEnroll = total == 0 ? 0.0 : (enroll / total * 100.0);
    final pctAct    = total == 0 ? 0.0 : (act    / total * 100.0);

    final sections = <PieChartSectionData>[
      PieChartSectionData(
        value: enroll,
        color: colorEnroll,
        radius: donutSize * .22,
        title: '',
      ),
      PieChartSectionData(
        value: act,
        color: colorAct,
        radius: donutSize * .22,
        title: '',
      ),
    ];

    final donut = SizedBox(
      height: donutSize,
      width: donutSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            PieChartData(
              sectionsSpace: 3, // petit espace entre les segments
              centerSpaceRadius: donutSize * .36, // trou plus petit
              sections: sections,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _fmtCurrency(total),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2D3E5E),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Total Revenue',
                style: TextStyle(color: Colors.black54),
              ),
            ],
          ),
        ],
      ),
    );


    final legendRight = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _LegendEntryRight(label: 'Inscriptions', amount: enroll, percent: pctEnroll, color: colorEnroll),
        const SizedBox(height: 12),
        _LegendEntryRight(label: 'Activités',    amount: act,    percent: pctAct,    color: colorAct),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.black12),
          ),
          child: Text(
            isMonthly ? _currentLabel(points, focusIndex) : 'This Year',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        donut,
        const SizedBox(width: 24),
        Flexible(flex: 2, child: legendRight),
      ],
    );
  }

  String _currentLabel(List<RevenuePoint> pts, int? idx) {
    if (pts.isEmpty) return 'This Month';
    final i = (idx ?? (DateTime.now().month - 1)).clamp(0, pts.length - 1);
    return pts[i].label;
  }

  String _fmtCurrency(double v) =>
      v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2);
}

class _LegendEntryRight extends StatelessWidget {
  final String label;
  final double amount;
  final double percent;
  final Color color;

  const _LegendEntryRight({
    required this.label,
    required this.amount,
    required this.percent,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4, height: 28,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('\$${amount.toStringAsFixed(amount.truncateToDouble()==amount ? 0 : 2)}',
                  style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withOpacity(.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('${percent.round()}%',
              style: TextStyle(color: color, fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}

// -------- utilitaires UI --------
class _Error extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _Error({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(message, textAlign: TextAlign.center),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh),
        label: const Text('Réessayer'),
      ),
    ]);
  }
}

class _EmptyChart extends StatelessWidget {
  final String label;
  const _EmptyChart({required this.label});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 240,
      alignment: Alignment.center,
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Text(label, style: const TextStyle(color: Colors.black54)),
    );
  }
}