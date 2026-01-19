// lib/models/enfant.dart
import 'classe.dart';

/// Résumé minimal d’un parent
class ParentSummary {
  final int id;
  final String? nomComplet;   // ex: user.name
  final String? telephone;

  ParentSummary({required this.id, this.nomComplet, this.telephone});

  factory ParentSummary.fromJson(Map<String, dynamic> json) => ParentSummary(
    id: json['id'] is int ? json['id'] : int.parse('${json['id']}'),
    nomComplet: json['nom_complet'] ??
        (json['user'] is Map ? (json['user']['name'] as String?) : null),
    telephone: json['telephone'] as String?,
  );

  /// Permet de construire un parent « minimal » à partir d’un id seul
  factory ParentSummary.fromId(int id) => ParentSummary(id: id);
}

class Enfant {
  final int? id;
  final String prenom;
  final String nom;
  final String sexe; // 'garçon' | 'fille'
  final DateTime dateNaissance; // date_naissance
  final int? classeId; // classe_id ou niveau_classe
  final String? allergies;
  final String? remarquesMedicales;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? contactUrgenceNom;
  final String? contactUrgenceTelephone;

  // Relations (optionnelles)
  final Classe? classe;
  final List<ParentSummary>? parents; // peut être null ou vide

  Enfant({
    this.id,
    required this.prenom,
    required this.nom,
    required this.sexe,
    required this.dateNaissance,
    this.classeId,
    this.allergies,
    this.remarquesMedicales,
    this.createdAt,
    this.updatedAt,
    this.classe,
    this.parents,
    this.contactUrgenceNom,
    this.contactUrgenceTelephone,
  });

  factory Enfant.fromJson(Map<String, dynamic> json) {
    // 1) parser la date (ex: "2019-05-12T00:00:00.000000Z")
    final dnRaw = json['date_naissance']?.toString();
    final dn = dnRaw != null ? DateTime.tryParse(dnRaw)! : DateTime(2018, 1, 1);

    // 2) récupérer classe_id (ou niveau_classe)
    final clsId = json['classe_id'] ?? json['niveau_classe'];

    // 3) construire la liste des parents depuis `parents` (objets) ou `parent_ids` (ids)
    List<ParentSummary>? parseParents() {
      if (json['parents'] is List) {
        return (json['parents'] as List)
            .whereType<Map>()
            .map((p) => ParentSummary.fromJson(p.cast<String, dynamic>()))
            .toList();
      }
      if (json['parent_ids'] is List) {
        final ids = (json['parent_ids'] as List)
            .map((e) => int.tryParse('$e'))
            .whereType<int>()
            .toList();
        return ids.map(ParentSummary.fromId).toList();
      }
      return null;
    }

    return Enfant(
      id: json['id'] as int?,
      prenom: (json['prenom'] ?? '').toString(),
      nom: (json['nom'] ?? '').toString(),
      sexe: (json['sexe'] ?? '').toString(),
      dateNaissance: dn,
      classeId: clsId == null ? null : int.tryParse('$clsId'),
      allergies: json['allergies']?.toString(),
      remarquesMedicales: json['remarques_medicales']?.toString(),
      contactUrgenceNom: json['contact_urgence_nom']?.toString(),
      contactUrgenceTelephone: json['contact_urgence_telephone']?.toString(),

      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      classe: json['classe'] is Map ? Classe.fromJson((json['classe'] as Map).cast<String, dynamic>()) : null,
      parents: parseParents(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'prenom': prenom,
    'nom': nom,
    'sexe': sexe,
    'date_naissance': dateNaissance.toIso8601String().split('T').first,
    'classe_id': classeId,
    'allergies': allergies,
    'remarques_medicales': remarquesMedicales,
  };

  Map<String, dynamic> toCreateJson() => {
    'prenom': prenom,
    'nom': nom,
    'sexe': sexe,
    'date_naissance': dateNaissance.toIso8601String().split('T').first,
    'classe_id': classeId,
    'allergies': allergies,
    'remarques_medicales': remarquesMedicales,
  };

  String get nomComplet => '$prenom $nom';

  int get age {
    final now = DateTime.now();
    var a = now.year - dateNaissance.year;
    final notYet =
        (now.month < dateNaissance.month) ||
            (now.month == dateNaissance.month && now.day < dateNaissance.day);
    if (notYet) a--;
    return a;
  }

  /// ✅ Liste d’IDs parents prête à afficher
  List<int> get parentIds => (parents ?? []).map((p) => p.id).toList();

  Enfant copyWith({
    int? id,
    String? prenom,
    String? nom,
    String? sexe,
    DateTime? dateNaissance,
    int? classeId,
    String? allergies,
    String? remarquesMedicales,
    DateTime? createdAt,
    DateTime? updatedAt,
    Classe? classe,
    List<ParentSummary>? parents,
  }) {
    return Enfant(
      id: id ?? this.id,
      prenom: prenom ?? this.prenom,
      nom: nom ?? this.nom,
      sexe: sexe ?? this.sexe,
      dateNaissance: dateNaissance ?? this.dateNaissance,
      classeId: classeId ?? this.classeId,
      allergies: allergies ?? this.allergies,
      remarquesMedicales: remarquesMedicales ?? this.remarquesMedicales,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      classe: classe ?? this.classe,
      parents: parents ?? this.parents,
    );
  }
}
