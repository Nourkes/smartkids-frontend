// lib/screens/educateur/educateur_emploi_annee_page.dart
import 'package:flutter/material.dart';
import '../../config/api_config.dart';
import '../../services/api_client.dart';
import '../../services/emploi_api.dart';
import '../../models/emploi_template.dart';
import '../../widgets/edu_top_bar.dart';
import '../../widgets/edu_side_drawer.dart';
class EducateurEmploiAnneePage extends StatefulWidget {
  const EducateurEmploiAnneePage({super.key});
  static const route = '/educateur/emplois/annee';

  @override
  State<EducateurEmploiAnneePage> createState() => _EducateurEmploiAnneePageState();
}

class _EducateurEmploiAnneePageState extends State<EducateurEmploiAnneePage> {
  late final EmploiApi _api;
  bool _loading = false;
  EmploiTemplate? _template;

  final Map<int, String> _dayName = const {
    1: 'Lundi', 2: 'Mardi', 3: 'Mercredi', 4: 'Jeudi', 5: 'Vendredi', 6: 'Samedi'
  };

  @override
  void initState() {
    super.initState();
    _api = EmploiApi(ApiClient());
    _fetch();
  }

  Map<int, List<EmploiSlot>> _groupByDay(List<EmploiSlot> slots) {
    final m = <int, List<EmploiSlot>>{};
    for (final s in slots) {
      m.putIfAbsent(s.jourSemaine, () => []).add(s);
    }
    for (final v in m.values) {
      v.sort((a, b) => a.debut.compareTo(b.debut));
    }
    return m;
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      if (!ApiConfig.isLoggedIn) {
        // si besoin: rediriger vers login
      }
      final tpl = await _api.getMyActiveTemplate();
      if (!mounted) return;
      setState(() => _template = tpl);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slots = _template?.slots ?? [];
    final grouped = _groupByDay(slots);
    final days = (grouped.keys.toList()..sort());

    return Scaffold(
      appBar: const EduTopBar(title: 'Emploi Annuel'),
      drawer: const EduSideDrawer(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_template != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Période: ${_template!.periodStart.toString().substring(0,10)} → '
                    '${_template!.periodEnd.toString().substring(0,10)}  '
                    '(v${_template!.version}, ${_template!.status})',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          if (slots.isEmpty)
            const Text('Aucun créneau trouvé.'),
          ...days.map((d) => Card(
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
                  ...grouped[d]!.map((s) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.schedule),
                    title: Text('${s.debut.substring(0,5)}–${s.fin.substring(0,5)}'),
                    subtitle: Text([
                      s.matiereNom ?? 'Matière #${s.matiereId}',
                      if (s.salleCode != null) '• Salle ${s.salleCode}',
                      if (s.classeNiveau != null) '• ${s.classeNiveau}',
                    ].join(' ')),

                    trailing: Text(s.status),
                  )
                  ),
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }
}
