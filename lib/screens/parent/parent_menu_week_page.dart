import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import '../../theme/app_colors.dart'; // baseUrl + headers (Bearer ...)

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
        map.putIfAbsent(
            weekday, () => {'lunch': MealCell.empty, 'snack': MealCell.empty});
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
          final lunchDesc = (m['lunch'] is Map)
              ? (m['lunch']['description'] ?? '').toString()
              : '';
          final lunchIng = (m['lunch'] is Map)
              ? (m['lunch']['ingredients'] ?? '').toString()
              : '';
          final snackDesc = (m['snack'] is Map)
              ? (m['snack']['description'] ?? '').toString()
              : '';
          final snackIng = (m['snack'] is Map)
              ? (m['snack']['ingredients'] ?? '').toString()
              : '';

          put(weekday, 'lunch', lunchDesc, lunchIng);
          put(weekday, 'snack', snackDesc, snackIng);
        } else {
          // format plat
          final type = (m['type_repas'] ?? '').toString(); // lunch/snack
          final desc = (m['description'] ?? '').toString();
          final ing = (m['ingredients'] ?? '').toString();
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
      backgroundColor: const Color(0xFFFFFFFF),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(
            Icons.chevron_left_rounded, // ✅ chevron simple
            size: 30,
            color: AppColors.pink,      // ✅ rose
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),

        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Repas De La Semaine',
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: AppColors.pink, // ✅ rose
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,
              color: Colors.black38,
              size: 24,
            ),
            onPressed: _loading ? null : _load, // ✅ CORRECT
          ),
        ],

      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text('Erreur: $_error'))
          : SizedBox.expand(
        // ✅ prend tout l’espace sous l’AppBar (responsive)
        child: _MealBoard(mealsByWeekday: _meals),
      ),
    );
  }
}

/* ======= design (visuel uniquement) ======= */

class _MealBoard extends StatelessWidget {
  const _MealBoard({required this.mealsByWeekday});
  final Map<int, Map<String, MealCell>> mealsByWeekday;

  static const _days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/weekly_meal_bg.png',
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),

        // Léger voile blanc pour retrouver le rendu “soft”
        Container(color: Colors.white.withOpacity(0.06)),

        // ✅ Padding INTERNE léger (pas de marge extérieure)
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 6),
              const Text(
                'Weekly Meal Planner',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF3F2B62),
                  letterSpacing: .2,
                ),
              ),
              const SizedBox(height: 10),

              Row(
                children: const [
                  SizedBox(width: 74),
                  Expanded(
                    child: Center(
                      child: Text(
                        'Lunch',
                        style: TextStyle(
                          color: Color(0xFF6EC6C1),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        'Snack',
                        style: TextStyle(
                          color: Color(0xFF6EC6C1),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              Expanded(
                child: Column(
                  children: List.generate(_days.length, (i) {
                    final weekday = i + 1; // 1..7
                    final data = mealsByWeekday[weekday] ??
                        const {'lunch': MealCell.empty, 'snack': MealCell.empty};
                    final lunch = data['lunch'] ?? MealCell.empty;
                    final snack = data['snack'] ?? MealCell.empty;

                    return Expanded(
                      child: _DayRow(
                        label: _days[i],
                        lunch: lunch,
                        snack: snack,
                        drawTopLine: i == 0,
                        drawBottomLine: true,
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.label,
    required this.lunch,
    required this.snack,
    required this.drawTopLine,
    required this.drawBottomLine,
  });

  final String label;
  final MealCell lunch;
  final MealCell snack;
  final bool drawTopLine;
  final bool drawBottomLine;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: const BoxDecoration(
            color: Color(0xFFFFD7DD),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x12000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              )
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              letterSpacing: .5,
              color: Color(0xFF1C1C1E),
            ),
          ),
        ),
        const SizedBox(width: 16),

        Expanded(
          child: CustomPaint(
            painter: _RowGridPainter(
              drawTop: drawTopLine,
              drawBottom: drawBottomLine,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Center(
                      child: _CellTextWithTooltip(
                        text: lunch.hasDescription ? lunch.description : '',
                        tooltip: lunch.hasIngredients
                            ? 'Ingrédients : ${lunch.ingredients}'
                            : null,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: _CellTextWithTooltip(
                        text: snack.hasDescription ? snack.description : '',
                        tooltip: snack.hasIngredients
                            ? 'Ingrédients : ${snack.ingredients}'
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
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
      style: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: Color(0xFF2C2C2E),
      ),
    );

    if (tooltip == null || tooltip!.trim().isEmpty) return child;

    return Tooltip(
      message: tooltip!,
      waitDuration: const Duration(milliseconds: 250),
      showDuration: const Duration(seconds: 6),
      preferBelow: true,
      child: child,
    );
  }
}

class _RowGridPainter extends CustomPainter {
  _RowGridPainter({required this.drawTop, required this.drawBottom});
  final bool drawTop;
  final bool drawBottom;

  static const _dashWidth = 7.0;
  static const _dashSpace = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFC9CED6)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    void drawDashedLine(Offset a, Offset b) {
      final v = b - a;
      final len = v.distance;
      if (len == 0) return;
      final dir = v / len;

      double d = 0;
      while (d < len) {
        final seg = (d + _dashWidth < len) ? _dashWidth : (len - d);
        canvas.drawLine(a + dir * d, a + dir * (d + seg), paint);
        d += _dashWidth + _dashSpace;
      }
    }

    final xMid = size.width / 2;

    // Verticale centrale
    drawDashedLine(Offset(xMid, 0), Offset(xMid, size.height));

    if (drawTop) {
      drawDashedLine(const Offset(0, 0), Offset(size.width, 0));
    }
    if (drawBottom) {
      drawDashedLine(Offset(0, size.height), Offset(size.width, size.height));
    }
  }

  @override
  bool shouldRepaint(covariant _RowGridPainter oldDelegate) {
    return oldDelegate.drawTop != drawTop ||
        oldDelegate.drawBottom != drawBottom;
  }
}
