import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;

import '../../models/menu.dart';
import '../../services/menu_api.dart';
import '../../theme/app_colors.dart';

class WeeklyMenuAdminPage extends StatefulWidget {
  const WeeklyMenuAdminPage({super.key});
  static const String route = '/admin/menus/weekly';

  @override
  State<WeeklyMenuAdminPage> createState() => _WeeklyMenuAdminPageState();
}

class _WeeklyMenuAdminPageState extends State<WeeklyMenuAdminPage> {
  late DateTime _monday;
  late final http.Client _http;
  late final MenuApi _menu;

  bool _showErrors = false;
  bool _loading = false;
  bool _saving = false;

  final _fmtNice = DateFormat('EEE d MMM', 'fr');

  final _lunchDesc = List.generate(7, (_) => TextEditingController());
  final _lunchIngs = List.generate(7, (_) => TextEditingController());
  final _snackDesc = List.generate(7, (_) => TextEditingController());
  final _snackIngs = List.generate(7, (_) => TextEditingController());

  @override
  void initState() {
    super.initState();
    _http = http.Client();
    _menu = MenuApi(_http);

    final now = DateTime.now();
    _monday = now.subtract(Duration(days: (now.weekday + 6) % 7));
    _loadWeek();
  }

  @override
  void dispose() {
    for (final c in [
      ..._lunchDesc,
      ..._lunchIngs,
      ..._snackDesc,
      ..._snackIngs
    ]) {
      c.dispose();
    }
    _http.close();
    super.dispose();
  }

  /* ================= VALIDATION JOUR ================= */

  bool _isDayInvalid(int i) {
    final ld = _lunchDesc[i].text.trim();
    final li = _lunchIngs[i].text.trim();
    final sd = _snackDesc[i].text.trim();
    final si = _snackIngs[i].text.trim();

    // ❌ un jour est invalide si AU MOINS un champ est vide
    return ld.isEmpty || li.isEmpty || sd.isEmpty || si.isEmpty;
  }


  bool _hasInvalidDays() {
    for (int i = 0; i < 6; i++) {
      if (_isDayInvalid(i)) return true;
    }
    return false;
  }


  /* ================= LOGIQUE METIER (INCHANGÉE) ================= */

  Future<void> _loadWeek() async {
    setState(() => _loading = true);
    try {
      final start = DateTime(_monday.year, _monday.month, _monday.day);
      final end = start.add(const Duration(days: 6));
      final list = await _menu.getMenusInRange(start, end);

      _clearFields();

      for (final m in list) {
        final idx = m.dateMenu.difference(start).inDays;
        if (idx < 0 || idx > 5) continue;

        if (m.typeRepas == 'lunch') {
          _lunchDesc[idx].text = m.description;
          _lunchIngs[idx].text = m.ingredients;
        } else {
          _snackDesc[idx].text = m.description;
          _snackIngs[idx].text = m.ingredients;
        }
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _clearFields() {
    setState(() {
      _showErrors = false;
      for (int i = 0; i < 6; i++) {
        _lunchDesc[i].clear();
        _lunchIngs[i].clear();
        _snackDesc[i].clear();
        _snackIngs[i].clear();
      }
    });
  }

  Future<void> _submitWeek({required bool replaceBefore}) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _showErrors = true;
    });

    if (_hasInvalidDays()) {
      _toast('Tous les jours (lundi à samedi) doivent être entièrement remplis.');
      setState(() => _saving = false);
      return;
    }

    try {
      final planned = <DailyMenu>[];

      for (int i = 0; i < 6; i++) {
        final date = _monday.add(Duration(days: i));
        final ld = _lunchDesc[i].text.trim();
        final li = _lunchIngs[i].text.trim();
        final sd = _snackDesc[i].text.trim();
        final si = _snackIngs[i].text.trim();

        if (ld.isEmpty && sd.isEmpty) continue;

        planned.add(
          DailyMenu(
            date: date,
            lunch: ld.isNotEmpty ? Meal(description: ld, ingredients: li) : null,
            snack: sd.isNotEmpty ? Meal(description: sd, ingredients: si) : null,
          ),
        );
      }

      for (final m in planned) {
        await _menu.saveDailyMenu(m);
      }

      await _loadWeek();
      _toast('Semaine enregistrée');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  /* ================= UI ================= */

  InputDecoration _dec(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: AppColors.fieldFill,
    contentPadding:
    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.fieldBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.fieldBorder),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final weekEnd = _monday.add(const Duration(days: 5));

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: SafeArea(
        child: Column(
          children: [
            /// HEADER
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_left, size: 28),
                    color: AppColors.lavender,
                    onPressed: () {
                      setState(() {
                        _monday = _monday.subtract(const Duration(days: 7));
                      });
                      _loadWeek();
                    },
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        const Text('Semaine',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textMuted)),
                        Text(
                          '${DateFormat('dd MMM', 'fr').format(_monday)} – '
                              '${DateFormat('dd MMM', 'fr').format(weekEnd)}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, size: 28),
                    color: AppColors.lavender,
                    onPressed: () {
                      setState(() {
                        _monday = _monday.add(const Duration(days: 7));
                      });
                      _loadWeek();
                    },
                  ),
                  TextButton(
                    onPressed: _clearFields,
                    child: const Text('Vider',
                        style: TextStyle(
                            color: AppColors.pink,
                            fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),

            if (_loading) const LinearProgressIndicator(minHeight: 2),

            /// JOURS (6)
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                itemCount: 6,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, i) {
                  final date = _monday.add(Duration(days: i));
                  final invalid = _showErrors && _isDayInvalid(i);

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: invalid ? AppColors.pink : AppColors.mint,
                        width: invalid ? 2 : 1.4,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.shadow,
                          blurRadius: 6,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _fmtNice.format(date).toUpperCase(),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                                child: _mealBlock(
                                    'Snack', _snackDesc[i], _snackIngs[i])),
                            const SizedBox(width: 12),
                            Expanded(
                                child: _mealBlock(
                                    'Lunch', _lunchDesc[i], _lunchIngs[i])),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            /// BOUTONS
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                      _saving ? null : () => _submitWeek(replaceBefore: false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.lavender,
                        side: const BorderSide(color: AppColors.lavender),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('Modifier'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed:
                      _saving ? null : () => _submitWeek(replaceBefore: true),
                      style: ButtonStyle(
                        backgroundColor: MaterialStateProperty.all(AppColors.lavender),
                        overlayColor: MaterialStateProperty.all(Colors.transparent),
                        elevation: MaterialStateProperty.all(0),
                        shape: MaterialStateProperty.all(
                          RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      child: const Text('Publier'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mealBlock(
      String title, TextEditingController d, TextEditingController i) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.lavender)),
        const SizedBox(height: 6),
        TextField(controller: d, maxLines: 2, decoration: _dec('Description')),
        const SizedBox(height: 6),
        TextField(controller: i, maxLines: 2, decoration: _dec('Ingrédients')),
      ],
    );
  }
}
