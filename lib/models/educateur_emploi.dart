// lib/models/educateur_emploi.dart
import 'emploi_template.dart';

class EducateurEmploi {
  final DateTime periodStart;
  final DateTime periodEnd;
  final List<EmploiSlot> slots;

  EducateurEmploi({
    required this.periodStart,
    required this.periodEnd,
    required this.slots,
  });

  factory EducateurEmploi.fromJson(Map<String, dynamic> j) {
    final slotsJson = (j['slots'] as List? ?? const []);
    return EducateurEmploi(
      periodStart: DateTime.parse(j['period_start'] as String),
      periodEnd: DateTime.parse(j['period_end'] as String),
      slots: slotsJson.map((e) => EmploiSlot.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}
