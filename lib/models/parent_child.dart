class ParentChild {
  final int id;
  final String nom;
  final String prenom;
  final String nomComplet;
  final int? classeId;
  final String? classeNom;
  final String? niveau; // stringifié pour éviter l’erreur int→String

  ParentChild({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.nomComplet,
    this.classeId,
    this.classeNom,
    this.niveau,
  });

  factory ParentChild.fromJson(Map<String, dynamic> j) {
    final classe = j['classe'];

    final int? cId = classe is Map
        ? (classe['id'] is int ? classe['id'] as int : int.tryParse('${classe['id']}'))
        : (j['classe_id'] is int ? j['classe_id'] as int : int.tryParse('${j['classe_id']}'));

    final String? cNom = classe is Map
        ? classe['nom']?.toString()
        : j['classe_nom']?.toString();

    final String? cNiveau = classe is Map
        ? classe['niveau']?.toString()
        : j['niveau']?.toString();

    return ParentChild(
      id: j['id'] is int ? j['id'] as int : int.parse('${j['id']}'),
      nom: (j['nom'] ?? '').toString(),
      prenom: (j['prenom'] ?? '').toString(),
      nomComplet: (j['nom_complet'] ?? '').toString(),
      classeId: cId,
      classeNom: cNom,
      niveau: cNiveau,
    );
  }
}
