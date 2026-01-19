import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../models/child_min.dart';
import '../../widgets/child_picker_sheet.dart';

import '../../config/api_config.dart';
import '../../theme/app_colors.dart';
import '../../widgets/course_card.dart';

class ParentEmploiAnneePage extends StatefulWidget {
  const ParentEmploiAnneePage({super.key});
  static const route = '/parent/emploi-annee';
  @override
  State<ParentEmploiAnneePage> createState() => _ParentEmploiAnneePageState();
}

class _ParentEmploiAnneePageState extends State<ParentEmploiAnneePage> {
  final http.Client _http = http.Client();

  bool _loading = true;
  String? _error;

  List<ChildMin> _children = [];
  ChildMin? _current;


  _Template? _template;

  static const Map<int, String> _dayName = {
    1: 'Lundi',
    2: 'Mardi',
    3: 'Mercredi',
    4: 'Jeudi',
    5: 'Vendredi',
    6: 'Samedi',
    7: 'Dimanche',
  };
  final palette = [
    AppColors.mint,
    AppColors.lavender,
    AppColors.yellow,
    AppColors.pink,
  ];

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
      _template = null;
    });

    try {
      _children = await _fetchChildren();
      _current = _children.firstWhere(
            (c) => c.classeId != null,
        orElse: () => _children.isNotEmpty ? _children.first : const ChildMin(id: null),
      );

      if (_current?.id == null) throw 'Aucun enfant trouvé pour ce parent.';
      await _loadTemplateForCurrentChild();

    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<List<ChildMin>> _fetchChildren() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/parent/enfants');
    final r = await _http.get(uri, headers: ApiConfig.headers);
    if (r.statusCode != 200) throw 'HTTP ${r.statusCode} /parent/enfants';

    final body = jsonDecode(utf8.decode(r.bodyBytes));
    final list = (body is Map && body['data'] is List) ? body['data'] as List : (body as List);

    return list.map((e) => ChildMin.fromAny(e)).toList();
  }


  Future<void> _loadTemplateForCurrentChild() async {
    final c = _current;
    if (c == null) return;

    if (c.classeId == null) {
      _template = null;
      return;
    }

    final uri = Uri.parse('${ApiConfig.baseUrl}/emplois/classe/${c.classeId}/template-active');
    final r = await _http.get(uri, headers: ApiConfig.headers);

    if (r.statusCode != 200) {
      _template = null; // pas de template publié
      return;
    }

    final j = jsonDecode(utf8.decode(r.bodyBytes));
    _template = _Template.fromAny(j);
  }

  Map<int, List<_Slot>> _groupByDay(List<_Slot> slots) {
    final map = <int, List<_Slot>>{};
    for (final s in slots) {
      map.putIfAbsent(s.jourSemaine, () => []).add(s);
    }
    for (final v in map.values) {
      v.sort((a, b) => a.debut.compareTo(b.debut));
    }
    return map;
  }

  /* ===================== Child picker (comme bulletin) ===================== */

  Future<void> _openChildPicker() async {
    if (_children.isEmpty) return;

    final picked = await showChildPickerBottomSheet(
      context: context,
      children: _children,
      selectedId: _current?.id,
    );

    if (picked != null) {
      await _changeChild(picked);
    }
  }


  Future<void> _changeChild(ChildMin child) async  {
    setState(() {
      _loading = true;
      _error = null;
      _current = child;
      _template = null;
    });

    try {
      await _loadTemplateForCurrentChild();
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  PreferredSizeWidget _minimalControlsUnderTitle() {
    final name = (_current?.name ?? 'Choisir un enfant').trim();

    return PreferredSize(
      preferredSize: const Size.fromHeight(44),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: InkWell(
          onTap: _openChildPicker,
          borderRadius: BorderRadius.circular(10),
          child: Row(
            children: [
              // ✅ icône enfant mauve, sans cercle
              Image.asset(
                'assets/icons/enfant.png',
                width: 23,
                height: 23,
                color: AppColors.lavender, // 🎨 couleur fixe mauve
                fit: BoxFit.contain,
              ),

              const SizedBox(width: 8),

              // Nom enfant
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),

              // flèche mauve
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 24,
                color: AppColors.lavender,
              ),
            ],
          ),
        ),
      ),
    );
  }



  /* ===================== UI ===================== */

  @override
  Widget build(BuildContext context) {
    final c = _current;
    final tpl = _template;
    final slots = tpl?.slots ?? const <_Slot>[];
    final grouped = _groupByDay(slots);
    final days = (grouped.keys.toList()..sort());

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
          'Emploi Du Temps',
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: AppColors.pink, // ✅ rose
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,      // ✅ version moderne
              color: Colors.black38,      // ✅ gris clair
              size: 24,
            ),
            onPressed: _loading ? null : _bootstrap,
          ),
        ],
        bottom: (_loading || _error != null) ? null : _minimalControlsUnderTitle(),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red),
          ),
        ),
      )
          : (c == null)
          ? const Center(child: Text('Aucun enfant.'))
          : (c.classeId == null)
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            "L’enfant ${c.name ?? ''} n’est pas encore affecté à une classe.",
            textAlign: TextAlign.center,
          ),
        ),
      )
          : (tpl == null || slots.isEmpty)
          ? const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text("Aucun template publié pour cette classe."),
        ),
      )
          : Container(
        color: AppColors.pageBg,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 2, right: 2, bottom: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Classe: ${c.classeName?.isNotEmpty == true ? c.classeName! : 'Classe #${c.classeId}'}',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  if (tpl.periodLabel.trim().isNotEmpty)
                    Text(
                      tpl.periodLabel, // ex: 2025-09-01 → 2026-06-30
                      style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w600),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            ...days.map((d) {
              final daySlots = grouped[d]!;
              return _DayCard(
                title: _dayName[d] ?? 'Jour $d',
                slots: daySlots,
                palette: palette,
              );
            }),

          ],
        ),
      ),
    );

  }
}

/* ===================== UI petites pièces ===================== */

class _InfoHeader extends StatelessWidget {
  final String classe;
  final String period;
  const _InfoHeader({required this.classe, required this.period});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lavender.withOpacity(0.04), // ← Beaucoup plus subtil
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lavender.withOpacity(0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Classe: $classe',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          const SizedBox(height: 6),
          Text(period, style: const TextStyle(color: Colors.black54, fontSize: 13)),
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  final String title;
  final List<_Slot> slots;
  final List<Color> palette;

  const _DayCard({
    required this.title,
    required this.slots,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.pageBg, // ← Blanc pur
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
          const SizedBox(height: 10),

          for (int i = 0; i < slots.length; i++) ...[
            Builder(builder: (_) {
              final s = slots[i];
              final border = palette[i % palette.length];

              final roomLabel = (s.salleCode ?? s.salleNom)?.trim();
              final room = (roomLabel != null && roomLabel.isNotEmpty)
                  ? 'Salle $roomLabel'
                  : (s.salleId != null ? 'Salle #${s.salleId}' : 'Salle —');


              final teacher = (s.educateurNom?.trim().isNotEmpty == true)
                  ? s.educateurNom!.trim()
                  : (s.educateurId != null ? 'Éducateur #${s.educateurId}' : '—');

              final title = (s.matiereNom?.trim().isNotEmpty == true)
                  ? s.matiereNom!.trim()
                  : (s.matiereId != null ? 'Matière #${s.matiereId}' : '—');

              return CourseCard(
                borderColor: border,
                timeRange: '${s.debut} - ${s.fin}',
                room: room,
                title: title,
                teacher: teacher,
                // icon: Icons.inventory_2_outlined, // si tu veux forcer l’icône "cube"
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  final _Slot slot;
  const _SlotTile({required this.slot});

  @override
  Widget build(BuildContext context) {
    final room = (slot.salleCode ?? slot.salleNom)?.trim();
    final teacher = (slot.educateurNom ?? (slot.educateurId != null ? 'Éducateur #${slot.educateurId}' : null));

    final subtitleParts = <String>[];
    if (slot.matiereNom?.trim().isNotEmpty == true) subtitleParts.add(slot.matiereNom!.trim());
    if (teacher != null && teacher.toString().trim().isNotEmpty) subtitleParts.add('• $teacher');
    if (room != null && room.isNotEmpty) subtitleParts.add('• Salle $room');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.mint.withOpacity(0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.mint.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule, color: Colors.black54),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${slot.debut} – ${slot.fin}',
                    style: const TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(
                  subtitleParts.isEmpty ? '—' : subtitleParts.join(' '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            slot.status,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: slot.status.toLowerCase().contains('locked')
                  ? Colors.orange
                  : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }
}

/* ===================== MODELS locaux ===================== */

class _Child {
  final int? id;
  final String? name;
  final int? classeId;
  final String? classeName;

  _Child({this.id, this.name, this.classeId, this.classeName});

  factory _Child.fromAny(dynamic j) {
    final m = Map<String, dynamic>.from(j as Map);
    return _Child(
      id: int.tryParse('${m['id']}'),
      name: (m['nom_complet'] ?? m['nomComplet'] ?? m['name'] ?? '').toString(),
      classeId: m['classe_id'] is int
          ? m['classe_id'] as int
          : int.tryParse('${m['classe_id'] ?? m['classeId'] ?? (m['classe']?['id']) ?? ''}'),
      classeName: (m['classe'] is Map ? (m['classe']['nom'] ?? m['classe']['name']) : null)?.toString(),
    );
  }

  factory _Child.empty() => _Child(id: null);
}

class _Template {
  final List<_Slot> slots;
  final String periodLabel;

  _Template({required this.slots, required this.periodLabel});

  factory _Template.fromAny(dynamic json) {
    final m = (json is Map) ? Map<String, dynamic>.from(json) : <String, dynamic>{};

    final data = (m['data'] is Map) ? Map<String, dynamic>.from(m['data']) : m;

    final rawSlots = (data['slots'] is List) ? (data['slots'] as List) : <dynamic>[];
    final slots = rawSlots.whereType<Map>().map((s) => _Slot.fromAny(s)).toList();
    if (rawSlots.isNotEmpty) {
      debugPrint('SLOT RAW KEYS: ${(rawSlots.first as Map).keys.toList()}');
      debugPrint('SLOT RAW: ${rawSlots.first}');
    }

    final start = (data['period_start'] ?? data['periodStart'] ?? '').toString();
    final end = (data['period_end'] ?? data['periodEnd'] ?? '').toString();
    final version = (data['version'] ?? '').toString();
    final status = (data['status'] ?? '').toString();

    final label = (start.isNotEmpty && end.isNotEmpty)
        ? '${start.substring(0, 10)} → ${end.substring(0, 10)}'
        : '';
    return _Template(slots: slots, periodLabel: label);

    return _Template(slots: slots, periodLabel: label.isEmpty ? '—' : label);
  }
}

class _Slot {
  final int jourSemaine;
  final String debut;
  final String fin;
  final String status;

  final int? matiereId;
  final String? matiereNom;

  final int? educateurId;
  final String? educateurNom;

  final int? salleId;
  final String? salleNom;
  final String? salleCode;

  _Slot({
    required this.jourSemaine,
    required this.debut,
    required this.fin,
    required this.status,
    this.matiereId,
    this.matiereNom,
    this.educateurId,
    this.educateurNom,
    this.salleId,
    this.salleNom,
    this.salleCode,
  });

  factory _Slot.fromAny(Map s) {
    final m = Map<String, dynamic>.from(s);

    // ✅ Ajoute ça ici (juste après "final m = ...")
    final salleMap =
    m['salle'] is Map ? Map<String, dynamic>.from(m['salle']) : null;

    String _hhmm(dynamic v) {
      final t = (v ?? '').toString();
      if (t.isEmpty) return '';
      final p = t.split(':');
      if (p.length >= 2) return '${p[0].padLeft(2, '0')}:${p[1].padLeft(2, '0')}';
      return t.length >= 5 ? t.substring(0, 5) : t;
    }

    return _Slot(
      jourSemaine: (m['jour_semaine'] ?? m['jourSemaine'] ?? 0) is int
          ? (m['jour_semaine'] ?? m['jourSemaine'] ?? 0) as int
          : int.tryParse('${m['jour_semaine'] ?? m['jourSemaine'] ?? 0}') ?? 0,
      debut: _hhmm(m['debut']),
      fin: _hhmm(m['fin']),
      status: (m['status'] ?? '').toString(),

      matiereId: int.tryParse('${m['matiere_id'] ?? m['matiereId'] ?? ''}'),
      matiereNom: (m['matiere_nom'] ??
          m['matiereNom'] ??
          (m['matiere'] is Map ? m['matiere']['nom'] : null))
          ?.toString(),

      educateurId: int.tryParse('${m['educateur_id'] ?? m['educateurId'] ?? ''}'),
      educateurNom: (m['educateur_nom'] ??
          m['educateurNom'] ??
          (m['educateur'] is Map ? m['educateur']['nom'] : null))
          ?.toString(),

      // ✅ Remplace la partie salle par celle-ci
      salleId: int.tryParse(
          '${m['salle_id'] ?? m['salleId'] ?? salleMap?['id'] ?? ''}'),
      salleNom: (m['salle_nom'] ??
          m['salleNom'] ??
          salleMap?['nom'] ??
          salleMap?['name'] ??
          m['salle'])
          ?.toString(),
      salleCode: (m['salle_code'] ??
          m['salleCode'] ??
          salleMap?['code'] ??
          salleMap?['code_salle'] ??
          m['room_code'])
          ?.toString(),
    );
  }

}
