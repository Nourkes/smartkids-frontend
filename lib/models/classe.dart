// lib/models/classe.dart
class Classe {
  final int? id;
  final String? nom;            // présent dans ton modèle Laravel
  final String niveau;          // requis pour l’UI (dropdown)
  final int? capaciteMax;       // capacite_max
  final String? description;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Classe({
    this.id,
    this.nom,
    required this.niveau,
    this.capaciteMax,
    this.description,
    this.createdAt,
    this.updatedAt,
  });

  factory Classe.fromJson(Map<String, dynamic> json) => Classe(
    id: json['id'],
    nom: json['nom'],
    niveau: (json['niveau'] ?? '').toString(),
    capaciteMax: json['capacite_max'],
    description: json['description'],
    createdAt: json['created_at'] != null
        ? DateTime.tryParse(json['created_at'].toString())
        : null,
    updatedAt: json['updated_at'] != null
        ? DateTime.tryParse(json['updated_at'].toString())
        : null,
  );

  @override
  String toString() => 'Classe(id: $id, niveau: $niveau)';
}
