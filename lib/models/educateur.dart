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

    if ((prenom == null || prenom.isEmpty) &&
        (nom == null || nom.isEmpty) &&
        userJson?['name'] != null) {
      final full = userJson!['name'].toString().trim();
      final sp = full.split(RegExp(r'\s+'));
      prenom = sp.isNotEmpty ? sp.first : null;
      nom = sp.length > 1 ? sp.sublist(1).join(' ') : null;
    }

    // relations
    final cls = <Classe>[];
    final acts = <Activite>[];
    if (j['classes'] is List) {
      for (final c in (j['classes'] as List)) {
        if (c is Map) cls.add(Classe.fromJson(c.cast<String, dynamic>()));
      }
    }
    if (j['activites'] is List) {
      for (final a in (j['activites'] as List)) {
        if (a is Map) acts.add(Activite.fromJson(a.cast<String, dynamic>()));
      }
    }

    return Educateur(
      id: _toInt(j['id']) ?? 0,
      userId: _toInt(j['user_id']),
      diplome: j['diplome']?.toString(),
      dateEmbauche: _toDate(j['date_embauche']),
      salaire: _toDouble(j['salaire']),
      nom: nom,
      prenom: prenom,
      user: userJson != null ? User.fromJson(userJson) : null,
      telephone: j['telephone']?.toString(),  // ✅
      photo: j['photo']?.toString(),          // ✅ (ex: "educateurs/xyz.webp")
      classes: cls,
      activites: acts,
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
