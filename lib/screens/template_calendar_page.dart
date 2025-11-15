import 'package:flutter/material.dart';
import '../services/api_client.dart';
import '../services/emploi_api.dart';
import '../models/emploi_template.dart';
import '../config/api_config.dart';

class TemplateCalendarPage extends StatefulWidget {
  const TemplateCalendarPage({super.key, required this.templateId});
  final int templateId;

  @override
  State<TemplateCalendarPage> createState() => _TemplateCalendarPageState();
}

class _TemplateCalendarPageState extends State<TemplateCalendarPage> {
  late final EmploiApi _api;
  bool _loading = false;
  EmploiTemplate? _tpl;

  final Map<int, String> _dayName = const {
    1: 'Lundi',
    2: 'Mardi',
    3: 'Mercredi',
    4: 'Jeudi',
    5: 'Vendredi',
    6: 'Samedi',
  };

  @override
  void initState() {
    super.initState();
    _api = EmploiApi(ApiClient());
    _fetch();
  }

  String _fmtTime(String raw) {
    // Accepte "HH:mm" ou "HH:mm:ss"
    if (raw.isEmpty) return raw;
    final parts = raw.split(':');
    if (parts.length >= 2) {
      final hh = parts[0].padLeft(2, '0');
      final mm = parts[1].padLeft(2, '0');
      return '$hh:$mm';
    }
    // fallback safe
    return raw.length >= 5 ? raw.substring(0, 5) : raw;
  }

  Map<int, List<EmploiSlot>> _groupByDay(List<EmploiSlot> slots) {
    final m = <int, List<EmploiSlot>>{};
    for (final s in slots) {
      m.putIfAbsent(s.jourSemaine, () => []).add(s);
    }
    for (final v in m.values) {
      v.sort((a, b) => sCompare(a.debut, b.debut));
    }
    return m;
  }

  int sCompare(String a, String b) => _fmtTime(a).compareTo(_fmtTime(b));

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      if (!ApiConfig.isLoggedIn) {
        await _api.login('admin1@smartkids.tn', 'Admin#2025!');
      }
      final t = await _api.getTemplateById(widget.templateId);
      if (!mounted) return;
      setState(() => _tpl = t);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Erreur: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slots = _tpl?.slots ?? const <EmploiSlot>[];
    final grouped = _groupByDay(slots);
    final days = (grouped.keys.toList()..sort());

    return Scaffold(
      appBar: AppBar(
        title: Text('Calendrier — template #${widget.templateId}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _fetch,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : slots.isEmpty
          ? const Center(child: Text('Aucun créneau.'))
          : RefreshIndicator(
        onRefresh: _fetch,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: days.map((d) {
            final items = grouped[d]!;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _dayName[d] ?? 'Jour $d',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...items.map((s) {
                      // Fallback salle: code -> nom -> #id
                      final salleLabel = s.salleCode ??
                          s.salleNom ??
                          (s.salleId != null ? '#${s.salleId}' : null);

                      final details = <String>[
                        s.matiereNom ?? 'Matière #${s.matiereId}',
                        '•',
                        s.educateurNom ??
                            'Éducateur #${s.educateurId}',
                        if (salleLabel != null &&
                            salleLabel.trim().isNotEmpty)
                          ...['•', 'Salle $salleLabel'],
                      ];

                      final start = _fmtTime(s.debut);
                      final end = _fmtTime(s.fin);

                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.schedule),
                        title: Text('$start – $end'),
                        subtitle: Text(details.join(' ')),
                        trailing: Text(s.status),
                      );
                    }),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
