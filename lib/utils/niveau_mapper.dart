class NiveauMapper {
  static int toInt(dynamic value) {
    if (value == null) return 0;

    if (value is int) return value;

    final v = value.toString().toLowerCase().trim();

    switch (v) {
      case 'préparatoire':
      case 'preparatoire':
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

  static String label(int niveau) {
    switch (niveau) {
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
