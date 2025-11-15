import 'calendar_day.dart';

class ChildCalendar {
  final String mois;
  final String moisLibelle;
  final List<CalendarDay> calendrier;
  final int totalJoursEcole;
  final int joursPresents;
  final int joursAbsents;
  final double tauxPresence;

  ChildCalendar({
    required this.mois,
    required this.moisLibelle,
    required this.calendrier,
    required this.totalJoursEcole,
    required this.joursPresents,
    required this.joursAbsents,
    required this.tauxPresence,
  });

  // 🔁 ALIAS en anglais (ce que la page utilise)
  String get month => mois;
  String get monthLabel => moisLibelle;
  List<CalendarDay> get days => calendrier;
  int get totalSchoolDays => totalJoursEcole;
  int get presentDays => joursPresents;
  int get absentDays => joursAbsents;
  double get presenceRate => tauxPresence;

  factory ChildCalendar.fromJson(Map<String, dynamic> j) {
    final list = (j['calendrier'] as List? ?? [])
        .whereType<Map>()
        .map((e) => CalendarDay.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final stats = (j['statistiques_mois'] as Map?) ?? const {};

    int _i(v) => v is int ? v : int.tryParse('$v') ?? 0;
    double _d(v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0.0;

    return ChildCalendar(
      mois: (j['mois'] ?? '').toString(),
      moisLibelle: (j['mois_libelle'] ?? '').toString(),
      calendrier: list,
      totalJoursEcole: _i(stats['total_jours_ecole']),
      joursPresents: _i(stats['jours_presents']),
      joursAbsents: _i(stats['jours_absents']),
      tauxPresence: _d(stats['taux_presence']),
    );
  }
}
