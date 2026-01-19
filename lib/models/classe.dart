// lib/models/classe.dart
class Classe {
  final int? id;
  final String? nom;            // EXISTANT
  final String niveau;          // EXISTANT
  final int? capaciteMax;       // EXISTANT
  final String? description;    // EXISTANT
  final DateTime? createdAt;    // EXISTANT
  final DateTime? updatedAt;    // EXISTANT

  // ================== AJOUTS (BACKEND) ==================
  final int? nombreEnfants;         // nombre_enfants
  final int? placesDisponibles;     // places_disponibles
  final bool? estComplete;          // est_complete
  // ======================================================

  Classe({
    this.id,
    this.nom,
    required this.niveau,
    this.capaciteMax,
    this.description,
    this.createdAt,
    this.updatedAt,

    // AJOUTS
    this.nombreEnfants,
    this.placesDisponibles,
    this.estComplete,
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

    // ===== AJOUTS BACKEND =====
    nombreEnfants: json['nombre_enfants'],
    placesDisponibles: json['places_disponibles'],
    estComplete: json['est_complete'],
  );

  @override
  String toString() => 'Classe(id: $id, niveau: $niveau)';
}
