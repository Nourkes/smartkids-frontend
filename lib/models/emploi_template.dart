// lib/models/emploi_template.dart
class EmploiTemplate {
  final int id;
  final int classeId;
  final String status; // draft|published
  final int version;
  final DateTime periodStart, periodEnd, effectiveFrom;
  final List<EmploiSlot> slots;

  EmploiTemplate({
    required this.id,
    required this.classeId,
    required this.status,
    required this.version,
    required this.periodStart,
    required this.periodEnd,
    required this.effectiveFrom,
    required this.slots,
  });

  static int _asInt(dynamic v) =>
      (v == null) ? 0 : (v is num ? v.toInt() : int.parse(v.toString()));

  static DateTime _asDate(dynamic v) {
    if (v == null) return DateTime.fromMillisecondsSinceEpoch(0);
    final s = v.toString();
    // supporte 'YYYY-MM-DD' et ISO
    return DateTime.tryParse(s) ??
        DateTime.tryParse('${s.substring(0, 10)}T00:00:00') ??
        DateTime.fromMillisecondsSinceEpoch(0);
  }

  factory EmploiTemplate.fromJson(Map<String, dynamic> j) {
    final rawSlots = j['slots'];
    final slotsList = (rawSlots is List)
        ? rawSlots
        .where((e) => e is Map)
        .map((e) => EmploiSlot.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList()
        : const <EmploiSlot>[];

    return EmploiTemplate(
      id: _asInt(j['id']),
      classeId: _asInt(j['classe_id'] ?? 0),
      status: (j['status'] ?? '').toString(),
      version: _asInt(j['version'] ?? 1),
      periodStart: _asDate(j['period_start']),
      periodEnd: _asDate(j['period_end']),
      effectiveFrom: _asDate(j['effective_from']),
      slots: slotsList,
    );
  }
}

class EmploiSlot {
  final int id;
  final int jourSemaine; // 1..6
  final String debut; // "HH:mm" ou "HH:mm:ss"
  final String fin;
  final int matiereId;
  final int educateurId;
  final int? salleId;
  final String status; // planned|locked|cancelled
  final String? matierePhoto;

  // enrichissements
  final String? matiereNom;
  final String? educateurNom;
  final String? salleCode;
  final String? salleNom;
  final String? classeNiveau;
  final String? classeNom;

  EmploiSlot({
    required this.id,
    required this.jourSemaine,
    required this.debut,
    required this.fin,
    required this.matiereId,
    required this.educateurId,
    required this.salleId,
    required this.status,
    this.matiereNom,
    this.educateurNom,
    this.salleCode,
    this.salleNom,
    this.classeNiveau,
    this.classeNom,
    this.matierePhoto,
  });

  static int _asInt(dynamic v) =>
      (v == null) ? 0 : (v is num ? v.toInt() : int.parse(v.toString()));
  static String? _asString(dynamic v) => v?.toString();

  static String? _matiereNomFrom(Map<String, dynamic> j) {
    final m = j['matiere'];
    if (m is Map && m['nom'] != null) return m['nom'].toString();
    return _asString(j['matiere_nom']);
  }

  static String? _educateurNomFrom(Map<String, dynamic> j) {
    final e = j['educateur'];
    if (e is Map) {
      final user = e['user'];
      if (user is Map && user['name'] != null) return user['name'].toString();
      if (e['nom'] != null) return e['nom'].toString();
    }
    return _asString(j['educateur_nom']);
  }

  static String? _salleCodeFrom(Map<String, dynamic> j) {
    final s = j['salle'];
    if (s is Map && s['code'] != null) return s['code'].toString();
    return _asString(j['salle_code']);
  }

  static String? _salleNomFrom(Map<String, dynamic> j) {
    final s = j['salle'];
    if (s is Map && s['nom'] != null) return s['nom'].toString();
    return _asString(j['salle_nom']);
  }

  factory EmploiSlot.fromJson(Map<String, dynamic> j) => EmploiSlot(
    id: _asInt(j['id']),
    jourSemaine: _asInt(j['jour_semaine']),
    debut: (j['debut'] ?? '').toString(),
    fin: (j['fin'] ?? '').toString(),
    matiereId: _asInt(j['matiere_id']),
    educateurId: _asInt(j['educateur_id']),
    salleId: j['salle_id'] == null ? null : _asInt(j['salle_id']),
    status: (j['status'] ?? 'planned').toString(),
    matiereNom: _matiereNomFrom(j),
    educateurNom: _educateurNomFrom(j),
    salleCode: _salleCodeFrom(j),
    salleNom: _salleNomFrom(j),
    classeNiveau: _asString(j['classe_niveau']),
    classeNom: _asString(j['classe_nom']),
    // supporte: plat (matiere_photo) ET objet (matiere.photo)
    matierePhoto: (j['matiere'] is Map)
        ? _asString((j['matiere'] as Map)['photo'])
        : _asString(j['matiere_photo']),
  );
}
