import 'enfant.dart';
import 'parent_model.dart';
import 'user.dart';

class CreateEnfantRequest {
  final Enfant enfant;
  final List<int>? parentsExistants;
  final ParentModel? nouveauParent;
  final User? nouveauUser;
  final String? motDePasse;

  CreateEnfantRequest._({
    required this.enfant,
    this.parentsExistants,
    this.nouveauParent,
    this.nouveauUser,
    this.motDePasse,
  });

  /// Enfant avec parent(s) existant(s)  -> POST /api/admin/enfants
  factory CreateEnfantRequest.existingParent({
    required Enfant enfant,
    required List<int> parentsExistants,
  }) {
    return CreateEnfantRequest._(
      enfant: enfant,
      parentsExistants: parentsExistants,
    );
  }

  /// Enfant avec nouveau parent         -> POST /api/admin/enfants/with-parent
  factory CreateEnfantRequest.newParent({
    required Enfant enfant,
    required ParentModel nouveauParent,
    required User nouveauUser,
    required String motDePasse,
  }) {
    return CreateEnfantRequest._(
      enfant: enfant,
      nouveauParent: nouveauParent,
      nouveauUser: nouveauUser,
      motDePasse: motDePasse,
    );
  }

  /// JSON attendu par EnfantController@store (parents existants)
  Map<String, dynamic> toExistingParentJson() => {
    ...enfant.toCreateJson(),
    // ATTENTION: la clé correcte côté back est 'parents'
    'parents': parentsExistants,
  };

  /// JSON attendu par EnfantController@storeWithParent (nouveau parent)
  Map<String, dynamic> toNewParentJson() {
    // On dérive prenom/nom à partir de nouveauUser.name si besoin
    String? prenom;
    String? nom;
    if (nouveauUser != null && nouveauUser!.name.trim().isNotEmpty) {
      final parts = nouveauUser!.name.trim().split(RegExp(r'\s+'));
      prenom = parts.isNotEmpty ? parts.first : null;
      nom = parts.length > 1 ? parts.sublist(1).join(' ') : null;
    }

    // Base enfant : champs A LA RACINE
    final enfantMap = enfant.toCreateJson();

    // Objet parent : merge des infos de ParentModel + infos d’identité/email/mdp
    final parentMap = {
      if (prenom != null) 'prenom': prenom,
      if (nom != null) 'nom': nom,
      if (nouveauUser != null) 'email': nouveauUser!.email,
      if (motDePasse != null) 'password': motDePasse,
      ...?nouveauParent?.toCreateJson(),
    };

    return {
      ...enfantMap,
      'parent': parentMap,
    };
  }

  bool get isExistingParent => parentsExistants != null && parentsExistants!.isNotEmpty;
  bool get isNewParent => nouveauParent != null && nouveauUser != null;
}
