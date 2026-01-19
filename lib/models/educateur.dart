// lib/models/educateur.dart
import 'user.dart';
import 'classe.dart';
import 'activite.dart';

class Educateur {
  final int id;
  final int? userId;
  final String? diplome;
  final DateTime? dateEmbauche;
  final double? salaire;
  final String? name;

  final String? nom;
  final String? prenom;
  final User? user;

  // ✅ NOUVEAUX CHAMPS
  final String? telephone;  // <- ajouté
  final String? photo;      // <- chemin/slug renvoyé par l’API (ex: "educateurs/abc.jpg")

  // Relations
  final List<Classe> classes;
  final List<Activite> activites;

  const Educateur({
    required this.id,
    this.userId,
    this.diplome,
    this.dateEmbauche,
    this.salaire,
    this.nom,
    this.prenom,
    this.user,
    this.telephone,
    this.photo,
    this.classes = const [],
    this.activites = const [],
    this.name,

  });

  String get displayName {
    final parts = [
      if (prenom != null && prenom!.trim().isNotEmpty) prenom!.trim(),
      if (nom != null && nom!.trim().isNotEmpty) nom!.trim(),
    ];
    final byFields = parts.join(' ').trim();
    if (byFields.isNotEmpty) return byFields;
    if (user != null && user!.name.trim().isNotEmpty) return user!.name.trim();
    return 'Éducateur #$id';
  }

  /// Construit une URL absolue vers l'image si ton API renvoie juste un chemin storage.
  /// Exemple: basePublic = "http://localhost:8000/storage"
  String? photoUrl(String basePublic) {
    if (photo == null || photo!.isEmpty) return null;
    final b = basePublic.endsWith('/') ? basePublic.substring(0, basePublic.length - 1) : basePublic;
    final p = photo!.startsWith('/') ? photo!.substring(1) : photo!;
    return '$b/$p';
  }

  // helpers
  static int? _toInt(dynamic v) => v is int ? v : int.tryParse('$v');
  static double? _toDouble(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    return double.tryParse('$v');
  }
  static DateTime? _toDate(dynamic v) =>
      (v == null || '$v'.isEmpty) ? null : DateTime.tryParse('$v');

  factory Educateur.fromJson(Map<String, dynamic> j) {
    final userJson = (j['user'] is Map)
        ? (j['user'] as Map).cast<String, dynamic>()
        : null;

    String? prenom = (j['prenom'] ?? userJson?['prenom'])?.toString();
    String? nom    = (j['nom']    ?? userJson?['nom'])?.toString();
    name: j['name']?.toString();

    // ✅ AJOUT ICI
    if ((prenom == null || prenom.isEmpty) &&
        (nom == null || nom.isEmpty) &&
        j['name'] != null) {
      final full = j['name'].toString().trim();
      final parts = full.split(RegExp(r'\s+'));
      prenom = parts.isNotEmpty ? parts.first : null;
      nom = parts.length > 1 ? parts.sublist(1).join(' ') : null;
    }

    return Educateur(
      id: int.tryParse('${j['id']}') ?? 0,
      userId: int.tryParse('${j['user_id']}'),
      diplome: j['diplome']?.toString(),
      salaire: _toDouble(j['salaire']),
      user: j['email'] != null
          ? User(
        id: null,
        name: j['name']?.toString() ?? '',
        email: j['email'].toString(),
        role: 'educateur', // valeur logique
      )
          : null,
      prenom: prenom,
      nom: nom,
      telephone: j['telephone']?.toString(),
      photo: j['photo']?.toString(),
      dateEmbauche: _toDate(j['date_embauche']), // ✅ ICI

    );
  }


  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'diplome': diplome,
    'date_embauche': dateEmbauche?.toIso8601String(),
    'salaire': salaire,
    'nom': nom,
    'prenom': prenom,
    'telephone': telephone,  // ✅
    'photo': photo,          // ✅ (on garde le chemin)
    if (user != null) 'user': user!.toJson(),
    'classes': classes.map((e) => {
      'id': e.id, 'nom': e.nom, 'niveau': e.niveau,
    }).toList(),
    'activites': activites.map((a) => {
      'id': a.id, 'nom': a.nom,
    }).toList(),
  };
}
