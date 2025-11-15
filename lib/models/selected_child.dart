// lib/models/selected_child.dart
class SelectedChild {
  final int enfantId;
  final int? classeId;
  final String label; // "Aya — Classe A102"

  SelectedChild({required this.enfantId, this.classeId, required this.label});

  Map<String,dynamic> toJson() => {
    'enfant_id': enfantId, 'classe_id': classeId, 'label': label,
  };
  factory SelectedChild.fromJson(Map<String,dynamic> j) => SelectedChild(
    enfantId: (j['enfant_id'] as num).toInt(),
    classeId: (j['classe_id'] as num?)?.toInt(),
    label: (j['label'] ?? '').toString(),
  );
}
