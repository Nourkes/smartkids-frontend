// lib/screens/emploi_classe_annee_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/emploi_api.dart';
import '../models/emploi_template.dart';

class EmploiClasseAnneePage extends StatefulWidget {
  const EmploiClasseAnneePage({super.key});
  static const route = '/admin/emplois/classe-annee';

  @override
  State<EmploiClasseAnneePage> createState() => _EmploiClasseAnneePageState();
}

class _EmploiClasseAnneePageState extends State<EmploiClasseAnneePage> {
  late final EmploiApi _api;
  final _classeIdCtrl = TextEditingController(text: '2');

  bool _loading = false;
  EmploiTemplate? _template;

  @override
  void initState() {
    super.initState();
    _api = EmploiApi(ApiClient());
  }

  Map<int, String> get _dayName => const {
    1: 'Lundi',
    2: 'Mardi',
    3: 'Mercredi',
    4: 'Jeudi',
    5: 'Vendredi',
    6: 'Samedi',
  };

  Map<int, List<EmploiSlot>> _groupByDay(List<EmploiSlot> slots) {
    final map = <int, List<EmploiSlot>>{};
    for (final s in slots) {
      map.putIfAbsent(s.jourSemaine, () => []).add(s);
    }
    for (final v in map.values) {
      v.sort((a, b) => a.debut.compareTo(b.debut));
    }
    return map;
  }

  Future<void> _fetch() async {
    FocusScope.of(context).unfocus();

    final raw = _classeIdCtrl.text.trim();
    final id = int.tryParse(raw);
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez saisir un identifiant de classe valide (chiffres uniquement).'),
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      if (!ApiConfig.isLoggedIn) {
        await _api.login('admin1@smartkids.tn', 'Admin#2025!');
      }
      final tpl = await _api.getActiveTemplateForClass(id);
      if (!mounted) return;
      setState(() => _template = tpl);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slots = _template?.slots ?? const <EmploiSlot>[];
    final grouped = _groupByDay(slots);
    final days = (grouped.keys.toList()..sort());

    return Scaffold(
      appBar: AppBar(title: const Text('Emploi (année)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _classeIdCtrl,
            keyboardType: TextInputType.visiblePassword, // clavier avec virgule
            inputFormatters: [
              // normalise les virgules exotiques en ","
              TextInputFormatter.withFunction((oldV, newV) {
                final t = newV.text
                    .replaceAll('\u200F','').replaceAll('\u200E','')
                    .replaceAll(RegExp(r'[،٬٫，；;]'), ',');
                return newV.copyWith(text: t, selection: TextSelection.collapsed(offset: t.length));
              }),
            ],
            decoration: const InputDecoration(labelText: 'Classe ID(s)'),
          ),
          const SizedBox(height: 12),

          FilledButton.icon(
            onPressed: _loading ? null : _fetch,
            icon: const Icon(Icons.search),
            label: _loading
                ? const Text('Chargement...')
                : const Text('Charger le template actif'),
          ),
          const SizedBox(height: 12),

          if (_template != null) ...[
            Text(
              'Période: ${_template!.periodStart.toString().substring(0, 10)} '
                  '→ ${_template!.periodEnd.toString().substring(0, 10)}  '
                  '(v${_template!.version}, ${_template!.status})',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
          ],

          if (slots.isEmpty)
            const Text('Aucun cours (aucun template publié pour cette classe).'),

          ...days.map((d) {
            final daySlots = grouped[d]!;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _dayName[d] ?? 'Jour $d',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...daySlots.map((s) {
                      // Construit la sous-ligne proprement avec ce que l’API renvoie
                      final parts = <String>[];
                      parts.add(s.matiereNom ?? 'Matière #${s.matiereId}');
                      parts.add('• ${s.educateurNom ?? 'Éducateur #${s.educateurId}'}');

                      final salleLabel = s.salleCode ?? s.salleNom;
                      if (salleLabel != null && salleLabel.trim().isNotEmpty) {
                        parts.add('• Salle $salleLabel');
                      } else if (s.salleId != null) {
                        // ✅ fallback si pas de code/nom mais on a l’ID
                        parts.add('• Salle #${s.salleId}');
                      }


                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.schedule),
                        title: Text('${s.debut.substring(0, 5)}–${s.fin.substring(0, 5)}'),
                        subtitle: Text(parts.join(' ')),
                        trailing: Text(s.status),
                      );
                    }),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
