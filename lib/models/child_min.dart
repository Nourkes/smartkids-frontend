class ChildMin {
  final int? id;
  final String? name;
  final int? classeId;
  final String? classeName;

  const ChildMin({this.id, this.name, this.classeId, this.classeName});

  factory ChildMin.fromAny(dynamic j) {
    final m = Map<String, dynamic>.from(j as Map);
    return ChildMin(
      id: int.tryParse('${m['id']}'),
      name: (m['nom_complet'] ?? m['nomComplet'] ?? m['name'] ?? '').toString(),
      classeId: m['classe_id'] is int
          ? m['classe_id'] as int
          : int.tryParse('${m['classe_id'] ?? m['classeId'] ?? (m['classe']?['id']) ?? ''}'),
      classeName: (m['classe'] is Map ? (m['classe']['nom'] ?? m['classe']['name']) : null)?.toString(),
    );
  }
}
