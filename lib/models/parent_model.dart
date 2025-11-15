// lib/models/parent_model.dart
import 'user.dart';

class EnfantSummary {
  final int id;
  final String prenom;
  final String nom;
  final DateTime? dateNaissance;
  final int? classeId;

  EnfantSummary({
    required this.id,
    required this.prenom,
    required this.nom,
    this.dateNaissance,
    this.classeId,
  });

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    if (s.isEmpty) return null;
    return DateTime.tryParse(s);
  }

  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim());
    return null;
  }

  factory EnfantSummary.fromJson(Map<String, dynamic> json) {
    final rawClasse = json['classe'];
    final int? parsedClasseId = _parseInt(
      json['classe_id'] ?? json['classeId'] ?? (rawClasse is Map ? rawClasse['id'] : null),
    );

    return EnfantSummary(
      id: _parseInt(json['id']) ?? 0,
      prenom: json['prenom']?.toString() ?? '',
      nom: json['nom']?.toString() ?? '',
      dateNaissance: _parseDate(json['date_naissance']),
      classeId: parsedClasseId,
    );
  }

  String get nomComplet => [prenom, nom].where((s) => s.trim().isNotEmpty).join(' ');
}

class ParentModel {
  final int? id;
  final int userId;
  final String telephone;
  final String? profession;
  final String? adresse;
  final String? contactUrgenceNom;
  final String? contactUrgenceTelephone;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  final User? user;
  final List<EnfantSummary>? enfants;

  ParentModel({
    this.id,
    required this.userId,
    required this.telephone,
    this.adresse,
    this.profession,
    this.contactUrgenceNom,
    this.contactUrgenceTelephone,
    this.createdAt,
    this.updatedAt,
    this.user,
    this.enfants,
  });

  static int? _parseInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim());
    return null;
  }

  factory ParentModel.fromJson(Map<String, dynamic> json) => ParentModel(
    id: _parseInt(json['id']),
    userId: _parseInt(json['user_id']) ?? 0,
    telephone: json['telephone']?.toString() ?? '',
    adresse: json['adresse']?.toString(),
    profession: json['profession']?.toString(),
    contactUrgenceNom: json['contact_urgence_nom']?.toString(),
    contactUrgenceTelephone: json['contact_urgence_telephone']?.toString(),
    createdAt: json['created_at'] != null
        ? DateTime.tryParse(json['created_at'].toString())
        : null,
    updatedAt: json['updated_at'] != null
        ? DateTime.tryParse(json['updated_at'].toString())
        : null,
    user: json['user'] is Map
        ? User.fromJson((json['user'] as Map).cast<String, dynamic>())
        : null,
    enfants: (json['enfants'] as List?)
        ?.whereType<Map>()
        .map((e) => EnfantSummary.fromJson(e.cast<String, dynamic>()))
        .toList(),
  );

  Map<String, dynamic> toCreateJson() => {
    'telephone': telephone,
    'adresse': adresse,
    'profession': profession,
    'contact_urgence_nom': contactUrgenceNom,
    'contact_urgence_telephone': contactUrgenceTelephone,
  };

  String get nomComplet => user?.name ?? 'Parent #$id';
  bool get hasContactUrgence =>
      (contactUrgenceNom != null && contactUrgenceNom!.isNotEmpty) &&
          (contactUrgenceTelephone != null && contactUrgenceTelephone!.isNotEmpty);
}
