// lib/models/menu.dart
class Meal {
  final String description;
  final String ingredients;

  Meal({required this.description, required this.ingredients});

  factory Meal.fromJson(Map<String, dynamic> j) => Meal(
    description: (j['description'] ?? '').toString(),
    ingredients: (j['ingredients'] ?? '').toString(),
  );

  Map<String, dynamic> toJson() => {
    'description': description,
    'ingredients': ingredients,
  };
}

class DailyMenu {
  final DateTime date;
  final Meal? lunch;
  final Meal? snack;

  DailyMenu({required this.date, this.lunch, this.snack})
      : assert(lunch != null || snack != null,
  'Au moins lunch ou snack doit être fourni');

  String get type {
    if (lunch != null && snack != null) return 'both';
    if (lunch != null) return 'lunch';
    return 'snack';
  }

  Map<String, dynamic> toDailyPayload() => {
    'date_menu': _iso(date),
    'type': type,
    if (lunch != null) 'lunch': lunch!.toJson(),
    if (snack != null) 'snack': snack!.toJson(),
  };

  static String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// Menu lu depuis l’API (pour peupler / supprimer)
class MenuEntry {
  final int id;
  final DateTime dateMenu;
  final String typeRepas; // 'lunch' | 'snack'
  final String description;
  final String ingredients;

  MenuEntry({
    required this.id,
    required this.dateMenu,
    required this.typeRepas,
    required this.description,
    required this.ingredients,
  });

  factory MenuEntry.fromJson(Map<String, dynamic> j) => MenuEntry(
    id: int.tryParse(j['id'].toString()) ?? 0,
    dateMenu: DateTime.parse(j['date_menu'].toString()),
    typeRepas: (j['type_repas'] ?? '').toString(),
    description: (j['description'] ?? '').toString(),
    ingredients: (j['ingredients'] ?? '').toString(),
  );
}
