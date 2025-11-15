// lib/models/activite.dart
import 'educateur.dart';

class Activite {
  final int id;
  final String nom;
  final String? description;
  final String? type;
  final String? dateActivite; // 'YYYY-MM-DD'
  final String? heureDebut;   // 'HH:mm'
  final String? heureFin;     // 'HH:mm'
  final String? prix;         // ex. "70 DT" ou "70"
  final String? imageUrl;     // URL publique
  final String? note;         // <— AJOUT

  /// <— AJOUTS pour l’édition/affichage
  final List<int>? educateurIds;        // ids bruts si renvoyés par l’API
  final List<Educateur>? educateurs;    // objets complets si inclus

  final double tileHeight; // 252 | 115 | 132

  Activite({
    required this.id,
    required this.nom,
    this.description,
    this.type,
    this.dateActivite,
    this.heureDebut,
    this.heureFin,
    this.prix,
    this.imageUrl,
    this.note,
    this.educateurIds,
    this.educateurs,
    this.tileHeight = 252,
  });

  /// ex: "09:00 - 10:30"
  String? get time =>
      (heureDebut != null && heureFin != null) ? '$heureDebut - $heureFin' : null;

  factory Activite.fromJson(Map<String, dynamic> j) {
    // essayer de récupérer des ids d’éducateurs même si seuls les objets sont renvoyés
    final edus = (j['educateurs'] as List?)
        ?.whereType<Map<String, dynamic>>()
        .map(Educateur.fromJson)
        .toList();

    final idsFromArray = (j['educateur_ids'] as List?)
        ?.map((e) => int.tryParse(e.toString()))
        .whereType<int>()
        .toList();

    final idsFallback = idsFromArray ?? edus?.map((e) => e.id).whereType<int>().toList();

    return Activite(
      id: j['id'] is int ? j['id'] : int.tryParse('${j['id']}') ?? 0,
      nom: j['nom'] ?? j['title'] ?? '',
      description: j['description'],
      type: j['type'],
      dateActivite: j['date_activite'] ?? j['date'],
      heureDebut: j['heure_debut'] ?? j['start_time'],
      heureFin: j['heure_fin'] ?? j['end_time'],
      prix: j['prix']?.toString(),
      imageUrl: j['image_url'] ?? j['image'] ?? j['banner'],
      note: j['note']?.toString(),
      educateurIds: idsFallback,
      educateurs: edus,
      tileHeight: switch ('${j['tile_height']}') {
        '115' => 115.0,
        '132' => 132.0,
        _     => 252.0,
      },
    );
  }

  Map<String, dynamic> toPayload() => {
    'nom': nom,
    'description': description,
    'type': type,
    'date_activite': dateActivite,
    'heure_debut': heureDebut,
    'heure_fin': heureFin,
    'prix': prix,
    'note': note,
    'educateur_ids': educateurIds,
  }..removeWhere((k, v) => v == null || (v is String && v.trim().isEmpty));
}
