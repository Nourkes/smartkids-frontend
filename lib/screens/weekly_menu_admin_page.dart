// lib/screens/admin/weekly_menu_admin_page.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;

import '../../models/menu.dart';
import '../../services/menu_api.dart'; // <-- on n'utilise plus ApiService pour les menus

class WeeklyMenuAdminPage extends StatefulWidget {
  const WeeklyMenuAdminPage({super.key});
  static const String route = '/admin/menus/weekly';

  @override
  State<WeeklyMenuAdminPage> createState() => _WeeklyMenuAdminPageState();
}

class _WeeklyMenuAdminPageState extends State<WeeklyMenuAdminPage> {
  late final DateTime _monday;
  late final http.Client _http;
  late final MenuApi _menu;              // <-- nouveau service

  final _fmtIso  = DateFormat('yyyy-MM-dd');
  final _fmtNice = DateFormat('EEE d MMM', 'fr');

  final _lunchDesc = List.generate(7, (_) => TextEditingController());
  final _lunchIngs = List.generate(7, (_) => TextEditingController());
  final _snackDesc = List.generate(7, (_) => TextEditingController());
  final _snackIngs = List.generate(7, (_) => TextEditingController());

  bool _loading = false;
  bool _saving  = false;

  @override
  void initState() {
    super.initState();
    _http = http.Client();
    _menu = MenuApi(_http);

    final now = DateTime.now();
    _monday = now.subtract(Duration(days: (now.weekday + 6) % 7)); // lundi courant
    _loadWeek();
  }

  @override
  void dispose() {
    for (final c in [..._lunchDesc, ..._lunchIngs, ..._snackDesc, ..._snackIngs]) {
      c.dispose();
    }
    _http.close();
    super.dispose();
  }

  /* ================== Chargement / Nettoyage ================== */

  Future<void> _loadWeek() async {
    setState(() => _loading = true);
    try {
      final start = DateTime(_monday.year, _monday.month, _monday.day);
      final end   = start.add(const Duration(days: 6));

      final list = await _menu.getMenusInRange(start, end); // <-- MenuApi

      _clearFields();

      for (final m in list) {
        final idx = m.dateMenu.difference(start).inDays;
        if (idx < 0 || idx > 6) continue;

        if (m.typeRepas == 'lunch') {
          _lunchDesc[idx].text = m.description;
          _lunchIngs[idx].text = m.ingredients;
        } else if (m.typeRepas == 'snack') {
          _snackDesc[idx].text = m.description;
          _snackIngs[idx].text = m.ingredients;
        }
      }
    } catch (e) {
      _toast('Erreur de chargement: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _clearFields() {
    for (var i = 0; i < 7; i++) {
      _lunchDesc[i].clear();
      _lunchIngs[i].clear();
      _snackDesc[i].clear();
      _snackIngs[i].clear();
    }
  }

  /* ================== Suppression côté serveur ================== */

  Future<void> _deleteWeekServerKeepFields() async {
    final start = DateTime(_monday.year, _monday.month, _monday.day);
    await _deleteWeekServerCommon(start, keepFields: true);
  }

  Future<void> _deleteWeekServerAndClearUI() async {
    if (_saving || _loading) return;
    setState(() => _saving = true);
    try {
      final start = DateTime(_monday.year, _monday.month, _monday.day);
      await _deleteWeekServerCommon(start, keepFields: false);
      _toast('Semaine supprimée.');
    } catch (e) {
      _toast('Suppression impossible: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteWeekServerCommon(DateTime monday, {required bool keepFields}) async {
    // 1) Essaye la suppression directe via MenuApi
    try {
      await _menu.deleteWeek(monday); // <-- MenuApi
    } catch (_) {
      // 2) Repli : récupération des ids + suppression unitaire
      final end  = monday.add(const Duration(days: 6));
      final list = await _menu.getMenusInRange(monday, end);
      for (final m in list) {
        try { await _menu.deleteMenu(m.id); } catch (_) {}
      }
    }
    if (!keepFields) _clearFields();
  }

  /* ================== Enregistrement / Publication ================== */

  Future<void> _submitWeek({required bool replaceBefore}) async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      // Prépare toutes les journées à envoyer
      final planned = <DailyMenu>[];
      for (int i = 0; i < 7; i++) {
        final date = _monday.add(Duration(days: i));
        final ld = _lunchDesc[i].text.trim();
        final li = _lunchIngs[i].text.trim();
        final sd = _snackDesc[i].text.trim();
        final si = _snackIngs[i].text.trim();

        final hasLunch = ld.isNotEmpty && li.isNotEmpty;
        final hasSnack = sd.isNotEmpty && si.isNotEmpty;
        if (!hasLunch && !hasSnack) continue;

        planned.add(
          DailyMenu(
            date: date,
            lunch: hasLunch ? Meal(description: ld, ingredients: li) : null,
            snack: hasSnack ? Meal(description: sd, ingredients: si) : null,
          ),
        );
      }

      if (replaceBefore) {
        if (planned.isEmpty) {
          _toast('Aucune saisie à publier.');
          return;
        }
        await _deleteWeekServerKeepFields(); // remplace proprement
      }

      int ok = 0, ko = 0;
      final failures = <String>[];
      for (final menu in planned) {
        try {
          await _menu.saveDailyMenu(menu); // <-- MenuApi
          ok++;
        } catch (e) {
          ko++;
          failures.add('${DateFormat('EEE dd/MM', 'fr').format(menu.date)} → $e');
        }
      }

      await _loadWeek(); // refléter la BD

      final title = replaceBefore ? 'Publication' : 'Mise à jour';
      final msg = '$title terminée • OK: $ok / KO: $ko';
      _toast(failures.isEmpty ? msg : '$msg\n${failures.join('\n')}');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /* ================== UI ================== */

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  InputDecoration _dec(String hint) => InputDecoration(
    hintText: hint,
    isDense: true,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final weekEnd = _monday.add(const Duration(days: 6));

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: const Text('Weekly Meal Planner', style: TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text('Semaine', style: TextStyle(fontSize: 11, color: Colors.black54)),
                Text(
                  '${DateFormat('dd MMM yyyy', 'fr').format(_monday)} — ${DateFormat('dd MMM yyyy', 'fr').format(weekEnd)}',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Barre d’actions
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Rafraîchir',
                    onPressed: _loading ? null : _loadWeek,
                    icon: const Icon(Icons.refresh),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _clearFields,
                    icon: const Icon(Icons.clear_all),
                    label: const Text('Vider les champs'),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    onPressed: (_saving || _loading) ? null : _deleteWeekServerAndClearUI,
                    icon: const Icon(Icons.delete_forever),
                    label: const Text('Supprimer la semaine'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 6),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(12.0),
                child: LinearProgressIndicator(minHeight: 2),
              ),

            // Liste des jours
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: 7,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (context, i) {
                  final date  = _monday.add(Duration(days: i));
                  final label = _fmtNice.format(date).toUpperCase();
                  final iso   = _fmtIso.format(date);

                  return Card(
                    elevation: 0.8,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Text(label, style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 14, letterSpacing: .2)),
                              const Spacer(),
                              Text(iso, style: const TextStyle(color: Colors.black45, fontSize: 12)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              // LUNCH
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text('Lunch',
                                        style: TextStyle(
                                            color: Colors.teal.shade400, fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 6),
                                    TextField(
                                      controller: _lunchDesc[i],
                                      decoration: _dec('Description'),
                                      maxLines: 2,
                                    ),
                                    const SizedBox(height: 6),
                                    TextField(
                                      controller: _lunchIngs[i],
                                      decoration: _dec('Ingrédients'),
                                      maxLines: 2,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              // SNACK
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text('Snack',
                                        style: TextStyle(
                                            color: Colors.teal.shade400, fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 6),
                                    TextField(
                                      controller: _snackDesc[i],
                                      decoration: _dec('Description'),
                                      maxLines: 2,
                                    ),
                                    const SizedBox(height: 6),
                                    TextField(
                                      controller: _snackIngs[i],
                                      decoration: _dec('Ingrédients'),
                                      maxLines: 2,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Boutons bas
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => _submitWeek(replaceBefore: false),
                      child: _saving
                          ? const SizedBox(width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Enregistrer (mise à jour)'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving
                          ? null
                          : () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Publier la semaine ?'),
                            content: const Text(
                                'Cette action remplace les menus existants de la semaine par ceux saisis.'),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text('Annuler')),
                              FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Publier')),
                            ],
                          ),
                        );
                        if (ok == true) await _submitWeek(replaceBefore: true);
                      },
                      child: const Text('Publier (remplacer)'),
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
}
