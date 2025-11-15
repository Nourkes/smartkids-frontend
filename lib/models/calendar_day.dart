class CalendarDay {
  final String date;
  final String jour;
  final String jourSemaine;
  final bool estWeekend;
  final String? statut;
  final bool aPresence;

  CalendarDay({
    required this.date,
    required this.jour,
    required this.jourSemaine,
    required this.estWeekend,
    this.statut,
    required this.aPresence,
  });

  // 🔁 ALIAS en anglais (ce que la page utilise)
  String get day => jour;
  String get weekday => jourSemaine;
  bool get weekend => estWeekend;
  String? get status => statut;
  bool get hasRecord => aPresence;

  factory CalendarDay.fromJson(Map<String, dynamic> j) => CalendarDay(
    date: (j['date'] ?? '').toString(),
    jour: (j['jour'] ?? '').toString(),
    jourSemaine: (j['jour_semaine'] ?? '').toString(),
    estWeekend: (j['est_weekend'] as bool?) ?? false,
    statut: (j['statut'] as String?),
    aPresence: (j['a_presence'] as bool?) ?? false,
  );
}
