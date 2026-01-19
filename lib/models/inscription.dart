class Inscription {
  final int id;

  // ───── Infos enfant / formulaire (EXISTANT) ─────
  final String enfantNom;
  final String? enfantPrenom;

  // ───── Infos inscription (EXISTANT) ─────
  final int niveauSouhaite; // ⚠️ toujours INT côté Flutter
  final String anneeScolaire;
  final String statut;
  final String? remarques;
  final String? dateInscription;

  // ───── Relations (EXISTANT) ─────
  final int? classeId;
  final String? classeNom;

  // =================================================
  // ============ 🔽 NOUVEAUX CHAMPS 🔽 ===============
  // =================================================

  // ───── Enfant ─────
  final String? genreEnfant;
  final String? dateNaissanceEnfant;
  final List<String>? problemesSante;
  final List<String>? allergies;
  final List<String>? medicaments;

  // ───── Parent ─────
  final String? nomParent;
  final String? prenomParent;
  final String? emailParent;
  final String? telephoneParent;
  final String? adresseParent;
  final String? professionParent;

  // ───── Contact urgence ─────
  final String? contactUrgenceNom;
  final String? contactUrgenceTelephone;

  // ───── Admin / suivi ─────
  final int? positionAttente;
  final String? remarquesAdmin;
  final String? dateTraitement;
  final int? traiteParAdminId;

  Inscription({
    // EXISTANT
    this.dateInscription,
    required this.id,
    required this.enfantNom,
    this.enfantPrenom,
    required this.niveauSouhaite,
    required this.anneeScolaire,
    required this.statut,
    this.remarques,
    this.classeId,
    this.classeNom,

    // NOUVEAUX
    this.genreEnfant,
    this.dateNaissanceEnfant,
    this.problemesSante,
    this.allergies,
    this.medicaments,
    this.nomParent,
    this.prenomParent,
    this.emailParent,
    this.telephoneParent,
    this.adresseParent,
    this.professionParent,
    this.contactUrgenceNom,
    this.contactUrgenceTelephone,
    this.positionAttente,
    this.remarquesAdmin,
    this.dateTraitement,
    this.traiteParAdminId,
  });

  /// 🔥 Mapping ROBUSTE niveau (INCHANGÉ)
  static int _mapNiveauToInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;

    final v = value.toString().toLowerCase().trim();
    switch (v) {
      case 'préparatoire':
      case 'preparatoire':
      case 'prep':
        return 1;
      case 'petite section':
      case 'petitesection':
      case 'ps':
        return 2;
      case 'moyenne section':
      case 'moyennesection':
      case 'ms':
        return 3;
      case 'grande section':
      case 'grandesection':
      case 'gs':
        return 4;
      default:
        return int.tryParse(v) ?? 0;
    }
  }

  /// ✅ Factory JSON SAFE (EXTENDUE)
  factory Inscription.fromJson(Map<String, dynamic> json) {
    return Inscription(
      // ===== EXISTANT =====
      id: int.parse(json['id'].toString()),
      enfantNom: json['nom_enfant'] ?? '',
      enfantPrenom: json['prenom_enfant'],
      niveauSouhaite: _mapNiveauToInt(json['niveau_souhaite']),
      anneeScolaire: json['annee_scolaire'] ?? '',
      statut: json['statut'] ?? '',
      remarques: json['remarques_admin'],
      classeId: json['classe_id'] == null
          ? null
          : int.parse(json['classe_id'].toString()),
      classeNom: json['classe']?['nom'],
      dateInscription: json['date_inscription'],

      // ===== NOUVEAUX =====
      genreEnfant: json['genre_enfant'],
      dateNaissanceEnfant: json['date_naissance_enfant'],
      problemesSante: (json['problemes_sante'] as List?)?.cast<String>(),
      allergies: (json['allergies'] as List?)?.cast<String>(),
      medicaments: (json['medicaments'] as List?)?.cast<String>(),

      nomParent: json['nom_parent'],
      prenomParent: json['prenom_parent'],
      emailParent: json['email_parent'],
      telephoneParent: json['telephone_parent'],
      adresseParent: json['adresse_parent'],
      professionParent: json['profession_parent'],

      contactUrgenceNom: json['contact_urgence_nom'],
      contactUrgenceTelephone: json['contact_urgence_telephone'],

      positionAttente: json['position_attente'],
      remarquesAdmin: json['remarques_admin'],
      dateTraitement: json['date_traitement'],
      traiteParAdminId: json['traite_par_admin_id'],
    );
  }

  /// 🧠 Helper UI (INCHANGÉ)
  String get niveauLabel {
    switch (niveauSouhaite) {
      case 1:
        return 'Préparatoire';
      case 2:
        return 'Petite Section';
      case 3:
        return 'Moyenne Section';
      case 4:
        return 'Grande Section';
      default:
        return 'Inconnu';
    }
  }
}
