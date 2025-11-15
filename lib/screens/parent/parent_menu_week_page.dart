import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart'; // baseUrl + headers (Bearer ...)

/// Petite structure pour une cellule (repas)
class MealCell {
  final String description;
  final String ingredients;
  const MealCell(this.description, this.ingredients);

  static const empty = MealCell('', '');

  bool get hasDescription => description.trim().isNotEmpty;
  bool get hasIngredients => ingredients.trim().isNotEmpty;
}

class ParentMenuWeekPage extends StatefulWidget {
  const ParentMenuWeekPage({super.key});
  static const route = '/parent/menu-week';

  @override
  State<ParentMenuWeekPage> createState() => _ParentMenuWeekPageState();
}

class _ParentMenuWeekPageState extends State<ParentMenuWeekPage> {
  /// Clé = 1..7 (Mon=1 … Sun=7), valeur = {'lunch': MealCell, 'snack': MealCell}
  Map<int, Map<String, MealCell>> _meals = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // ⚠️ route parent
      final uri = Uri.parse('${ApiConfig.baseUrl}/parent/menus/weekly/current');
      final res = await http.get(uri, headers: ApiConfig.headers);
      if (res.statusCode != 200) {
        throw 'HTTP ${res.statusCode}';
      }
      final dynamic body = jsonDecode(utf8.decode(res.bodyBytes));

      // on récupère toujours une liste (data ou racine)
      final List raw = (body is Map && body['data'] is List)
          ? (body['data'] as List)
          : (body is List ? body : const []);

      final map = <int, Map<String, MealCell>>{};

      void put(int weekday, String type, String desc, String ing) {
        if (desc.trim().isEmpty && ing.trim().isEmpty) return;
        map.putIfAbsent(weekday, () => {'lunch': MealCell.empty, 'snack': MealCell.empty});
        map[weekday]![type] = MealCell(desc.trim(), ing.trim());
      }

      // Parcours unique qui gère les 2 formats:
      // - combiné: {date_menu, lunch:{description,ingredients}?, snack:{description,ingredients}?}
      // - plat:    {date_menu, type_repas, description, ingredients}
      for (final e in raw) {
        if (e is! Map) continue;
        final m = e.cast<String, dynamic>();

        final dateStr = (m['date_menu'] ?? m['date'] ?? '').toString();
        final date = DateTime.tryParse(dateStr);
        if (date == null) continue;
        final weekday = date.weekday; // 1..7

        if (m.containsKey('lunch') || m.containsKey('snack')) {
          // format combiné
          final lunchDesc = (m['lunch'] is Map) ? (m['lunch']['description'] ?? '').toString() : '';
          final lunchIng  = (m['lunch'] is Map) ? (m['lunch']['ingredients'] ?? '').toString() : '';
          final snackDesc = (m['snack'] is Map) ? (m['snack']['description'] ?? '').toString() : '';
          final snackIng  = (m['snack'] is Map) ? (m['snack']['ingredients'] ?? '').toString() : '';

          put(weekday, 'lunch', lunchDesc, lunchIng);
          put(weekday, 'snack', snackDesc, snackIng);
        } else {
          // format plat
          final type = (m['type_repas'] ?? '').toString(); // lunch/snack
          final desc = (m['description'] ?? '').toString();
          final ing  = (m['ingredients'] ?? '').toString();
          if (type == 'lunch' || type == 'snack') {
            put(weekday, type, desc, ing);
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _meals = map;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        title: const Text('Repas de la semaine'),
        actions: [
          IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text('Erreur: $_error'))
          : Center(
        child: AspectRatio(
          aspectRatio: 9 / 18,
          child: _MealBoard(mealsByWeekday: _meals),
        ),
      ),
    );
  }
}

/* ======= design ======= */

class _MealBoard extends StatelessWidget {
  const _MealBoard({required this.mealsByWeekday});
  final Map<int, Map<String, MealCell>> mealsByWeekday;

  static const _days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/weekly_meal_bg.png',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
          // Si besoin de plus de contraste :
          // Container(color: Colors.white.withOpacity(0.90)),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 4),
                const Text(
                  'Weekly Meal Planner',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .2,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: const [
                    SizedBox(width: 64),
                    Expanded(
                      child: Center(
                        child: Text(
                          'Lunch',
                          style: TextStyle(color: Color(0xFF55B3AE), fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Center(
                        child: Text(
                          'Snack',
                          style: TextStyle(color: Color(0xFF55B3AE), fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: ListView.separated(
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _days.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final weekday = i + 1;
                      final data = mealsByWeekday[weekday] ??
                          const {'lunch': MealCell.empty, 'snack': MealCell.empty};
                      final lunch = data['lunch'] ?? MealCell.empty;
                      final snack = data['snack'] ?? MealCell.empty;
                      return _DayRow(label: _days[i], lunch: lunch, snack: snack);
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.label, required this.lunch, required this.snack});
  final String label;
  final MealCell lunch;
  final MealCell snack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 66,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: Color(0xFFFFE0E4),
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Color(0x15000000), blurRadius: 6, offset: Offset(0, 2))],
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: .4),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _DottedCell(
              child: _CellTextWithTooltip(
                text: lunch.hasDescription ? lunch.description : '—',
                tooltip: lunch.hasIngredients ? 'Ingrédients : ${lunch.ingredients}' : null,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _DottedCell(
              child: _CellTextWithTooltip(
                text: snack.hasDescription ? snack.description : '—',
                tooltip: snack.hasIngredients ? 'Ingrédients : ${snack.ingredients}' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CellTextWithTooltip extends StatelessWidget {
  const _CellTextWithTooltip({required this.text, this.tooltip});
  final String text;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final child = Text(
      text,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 13.5),
    );

    // Tooltip : hover sur web/desktop, appui long sur mobile
    if (tooltip == null || tooltip!.trim().isEmpty) return child;

    return Tooltip(
      message: tooltip!,
      waitDuration: const Duration(milliseconds: 300),
      showDuration: const Duration(seconds: 6),
      preferBelow: true,
      child: child,
    );
  }
}

class _DottedCell extends StatelessWidget {
  const _DottedCell({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DottedBorderPainter(),
      child: Container(
        height: 58,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: child,
      ),
    );
  }
}

class _DottedBorderPainter extends CustomPainter {
  static const _dashWidth = 6.0;
  static const _dashSpace = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFCDD6DF)
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;

    void draw(Offset a, Offset b) {
      final v = b - a, len = v.distance, dir = v / len;
      double d = 0;
      while (d < len) {
        final seg = (d + _dashWidth < len) ? _dashWidth : len - d;
        canvas.drawLine(a + dir * d, a + dir * (d + seg), paint);
        d += _dashWidth + _dashSpace;
      }
    }

    draw(const Offset(0, 0), Offset(size.width, 0));
    draw(Offset(0, size.height), Offset(size.width, size.height));
    draw(Offset(size.width / 2, 0), Offset(size.width / 2, size.height));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
