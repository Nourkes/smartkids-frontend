import 'package:flutter/material.dart';

import '../../config/api_config.dart';
import '../../services/api_client.dart';
import '../../services/emploi_api.dart';
import '../../models/emploi_template.dart';
import '../../widgets/edu_top_bar.dart';
import '../../widgets/edu_side_drawer.dart';
import '../../theme/app_colors.dart';

class EducateurEmploiAnneePage extends StatefulWidget {
  const EducateurEmploiAnneePage({super.key});
  static const route = '/educateur/emplois/annee';

  @override
  State<EducateurEmploiAnneePage> createState() =>
      _EducateurEmploiAnneePageState();
}
bool _hasValidPeriod(EmploiTemplate t) {
  return t.periodStart.year > 1971 && t.periodEnd.year > 1971;
}

class _EducateurEmploiAnneePageState
    extends State<EducateurEmploiAnneePage> {
  late final EmploiApi _api;
  bool _loading = false;
  EmploiTemplate? _template;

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

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      if (!ApiConfig.isLoggedIn) {}
      final tpl = await _api.getMyActiveTemplate();
      if (!mounted) return;
      setState(() => _template = tpl);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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

  @override
  Widget build(BuildContext context) {
    final slots = _template?.slots ?? [];
    final grouped = _groupByDay(slots);
    final days = (grouped.keys.toList()..sort());

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: const EduTopBar(title: 'Emploi Annuel'),
      drawer: const EduSideDrawer(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : slots.isEmpty
          ? const Center(child: Text('Aucun créneau trouvé.'))
          : ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
        children: [
          if (_template != null && _hasValidPeriod(_template!))
            _PeriodHeader(
              text:
              'Période: ${_template!.periodStart.toString().substring(0, 10)} → '
                  '${_template!.periodEnd.toString().substring(0, 10)} '
                  '(v${_template!.version})',
            ),


          const SizedBox(height: 12),

          ...days.map((d) {
            return _DayCard(
              title: _dayName[d] ?? 'Jour $d',
              slots: grouped[d]!,
            );
          }),
        ],
      ),
    );
  }
}

/* ================= UI ONLY ================= */

class _PeriodHeader extends StatelessWidget {
  final String text;
  const _PeriodHeader({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lavender.withOpacity(.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lavender.withOpacity(.2)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: Colors.black87,
        ),
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  final String title;
  final List<EmploiSlot> slots;

  const _DayCard({
    required this.title,
    required this.slots,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 10),

          ...slots.map((s) => _SlotTile(slot: s)),
        ],
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  final EmploiSlot slot;
  const _SlotTile({required this.slot});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.mint.withOpacity(.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.mint.withOpacity(.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule, color: Colors.black54),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${slot.debut.substring(0, 5)} – ${slot.fin.substring(0, 5)}',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    slot.matiereNom ?? 'Matière #${slot.matiereId}',
                    if (slot.salleCode != null)
                      '• Salle ${slot.salleCode}',
                    if (slot.classeNiveau != null)
                      '• ${slot.classeNiveau}',
                  ].join(' '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

        ],
      ),
    );
  }
}
