// lib/screens/parent/parent_schedule_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import '../../theme/app_colors.dart';

// ✅ utilise TON child picker commun
import '../../models/child_min.dart';
import '../../widgets/child_picker_sheet.dart';

class ParentSchedulePage extends StatefulWidget {
  const ParentSchedulePage({super.key});
  static const route = '/parent/schedule';

  @override
  State<ParentSchedulePage> createState() => _ParentSchedulePageState();
}

class _ParentSchedulePageState extends State<ParentSchedulePage> {
  final http.Client _http = http.Client();

  bool _loading = true;
  String? _error;

  // ✅ ChildMin + sélection
  List<ChildMin> _children = [];
  ChildMin? _current;

  DateTime _selectedDay = DateTime.now();
  List<_Slot> _slots = [];

  // Palette douce
  static const _cPurple = Color(0xFFA19AD3);
  static const _cGreen = Color(0xFFA1D6CB);
  static const _cRed = Color(0xFFFF8383);
  static const _cYellow = Color(0xFFFFF574);

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _http.close();
    super.dispose();
  }

  bool _sameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _hhmm(String raw) {
    if (raw.isEmpty) return raw;
    final p = raw.split(':');
    if (p.length >= 2) return '${p[0].padLeft(2, '0')}:${p[1].padLeft(2, '0')}';
    return raw.substring(0, raw.length >= 5 ? 5 : raw.length);
  }

  DateTime _timeOnDay(DateTime day, String hhmm) {
    final p = hhmm.split(':');
    final h = int.tryParse(p[0]) ?? 0;
    final m = int.tryParse(p.length > 1 ? p[1] : '0') ?? 0;
    return DateTime(day.year, day.month, day.day, h, m);
  }

  String _fmtHM(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  String _monthLabelFr(int month) {
    const m = [
      'janvier','février','mars','avril','mai','juin',
      'juillet','août','septembre','octobre','novembre','décembre'
    ];
    return m[month - 1];
  }

  /* ===================== DATA ===================== */

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      _children = await _fetchChildren();

      // ✅ choisir enfant par défaut (avec classe si possible)
      _current = _children.firstWhere(
            (c) => c.classeId != null,
        orElse: () => _children.isNotEmpty ? _children.first : (ChildMin(id: null)),
      );

      if (_current?.id == null) {
        throw 'Aucun enfant trouvé pour ce parent.';
      }

      await _loadSlots();
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ✅ Convertit ce que renvoie /parent/enfants en ChildMin (sans dépendre d’une factory)
  ChildMin _childMinFromAny(dynamic j) {
    final m = Map<String, dynamic>.from(j as Map);

    final nom = (m['nom'] ?? '').toString();
    final prenom = (m['prenom'] ?? '').toString();
    final full = (m['nom_complet'] ??
        m['nomComplet'] ??
        m['name'] ??
        ('$prenom $nom').trim())
        .toString();

    final classeId = m['classe_id'] is int
        ? m['classe_id'] as int
        : int.tryParse('${m['classe_id'] ?? m['classeId'] ?? (m['classe']?['id']) ?? ''}');

    final classeName = (m['classe_name'] ??
        m['classeName'] ??
        (m['classe'] is Map ? (m['classe']['nom'] ?? m['classe']['name']) : null))
        ?.toString();

    return ChildMin(
      id: int.tryParse('${m['id']}'),
      name: full.trim().isEmpty ? null : full.trim(),
      classeId: classeId,
      classeName: classeName?.trim(),
    );
  }

  Future<List<ChildMin>> _fetchChildren() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/parent/enfants');
    final r = await _http.get(uri, headers: ApiConfig.headers);
    if (r.statusCode != 200) throw 'HTTP ${r.statusCode} /parent/enfants';

    final body = jsonDecode(utf8.decode(r.bodyBytes));
    final list = (body is Map && body['data'] is List)
        ? body['data'] as List
        : (body as List);

    return list.map(_childMinFromAny).toList();
  }

  Future<void> _loadSlots() async {
    final c = _current;
    if (c == null || c.classeId == null) {
      _slots = [];
      return;
    }

    final uri = Uri.parse('${ApiConfig.baseUrl}/emplois/classe/${c.classeId}/template-active');
    final r = await _http.get(uri, headers: ApiConfig.headers);

    if (r.statusCode != 200) {
      _slots = [];
      return;
    }

    final j = jsonDecode(utf8.decode(r.bodyBytes));

    final rawSlots = (j is Map && j['slots'] is List)
        ? j['slots'] as List
        : (j is Map && j['data'] is Map && (j['data']['slots'] is List))
        ? j['data']['slots'] as List
        : <dynamic>[];

    final all = rawSlots.map((e) => _Slot.fromAny(e)).toList();

    final dow = _selectedDay.weekday;
    final filtered = all.where((s) => s.jourSemaine == dow).toList()
      ..sort((a, b) => _hhmm(a.debut).compareTo(_hhmm(b.debut)));

    _slots = filtered;
  }

  Future<void> _changeChild(ChildMin child) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _current = child;
      await _loadSlots();
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeDay(DateTime day) async {
    setState(() {
      _loading = true;
      _error = null;
      _selectedDay = day;
    });
    try {
      await _loadSlots();
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /* ===================== CHILD PICKER (COMMUN) ===================== */

  Future<void> _openChildPicker() async {
    if (_children.isEmpty) return;

    final picked = await showChildPickerBottomSheet(
      context: context,
      children: _children,
      selectedId: _current?.id,
    );

    if (!mounted) return;
    if (picked != null && picked.id != null && picked.id != _current?.id) {
      await _changeChild(picked);
    }
  }

  /* ===================== HEADER (dropdown SANS date à côté) ===================== */

  PreferredSizeWidget _minimalControlsUnderTitle() {
    final name = (_current?.name ?? 'Choisir').trim();

    return PreferredSize(
      preferredSize: const Size.fromHeight(44),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _openChildPicker,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                  child: Row(
                    children: [
                      // ✅ icône enfant (mauve) comme le picker
                      Image.asset(
                        'assets/icons/enfant.png',
                        width: 24,
                        height: 24,
                        color: AppColors.lavender,       // ✅ mauve
                        colorBlendMode: BlendMode.srcIn,
                      ),


                      const SizedBox(width: 8),

                      Expanded(
                        child: Text(
                          name.isEmpty ? 'Choisir un enfant' : name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: Colors.black87,
                          ),
                        ),
                      ),

                      const SizedBox(width: 6),

                      // ✅ chevron mauve
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 23,
                        color: AppColors.lavender,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  /* ===================== CALENDAR CARD ===================== */

  Widget _calendarCard() {
    final monday = _selectedDay.subtract(Duration(days: _selectedDay.weekday - 1));
    final days = List.generate(7, (i) => monday.add(Duration(days: i)));

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints.tightFor(width: 360, height: 180),
        child: Container(
          margin: const EdgeInsets.only(top: 10),
          decoration: BoxDecoration(
            color: _cPurple,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x33000000),
                blurRadius: 18,
                spreadRadius: 2,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left, color: Colors.white),
                      onPressed: () => _changeDay(_selectedDay.subtract(const Duration(days: 7))),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          _monthLabelFr(_selectedDay.month),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right, color: Colors.white),
                      onPressed: () => _changeDay(_selectedDay.add(const Duration(days: 7))),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _DayLabel('lun'),
                    _DayLabel('mar'),
                    _DayLabel('mer'),
                    _DayLabel('jeu'),
                    _DayLabel('ven'),
                    _DayLabel('sam'),
                    _DayLabel('dim'),
                  ],
                ),
                const SizedBox(height: 19),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: days.map((d) {
                    final isSelected = _sameDate(d, _selectedDay);
                    return InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _changeDay(d),
                      child: Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected ? _cGreen : Colors.white24,
                        ),
                        child: Text(
                          '${d.day}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isSelected ? Colors.black87 : Colors.white,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /* ===================== CONTENT ===================== */

  Widget _content() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_current == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text("Aucun enfant trouvé pour ce parent."),
      );
    }

    if (_current!.classeId == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text("L’enfant ${_current!.name ?? ''} n’est pas encore affecté à une classe."),
      );
    }

    if (_slots.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text("Aucun cours ce jour."),
      );
    }

    final sorted = [..._slots]..sort((a, b) => _hhmm(a.debut).compareTo(_hhmm(b.debut)));

    final entries = <_TimelineEntry>[];
    DateTime? lastEnd;
    for (final s in sorted) {
      final start = _timeOnDay(_selectedDay, s.debut);
      final end = _timeOnDay(_selectedDay, s.fin);

      if (lastEnd != null && start.isAfter(lastEnd)) {
        entries.add(_TimelineEntry.breakRow(start: lastEnd!, end: start, label: "Pause"));
      }
      entries.add(_TimelineEntry.slot(start: start, end: end, slot: s));
      lastEnd = end;
    }

    final palette = [_cRed, _cYellow, _cGreen, _cPurple];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        children: List.generate(entries.length, (i) {
          final e = entries[i];
          final color = e.isBreak ? Colors.black12 : palette[i % palette.length];

          return _TimelineRow(
            leftTime: _fmtHM(e.start),
            isBreak: e.isBreak,
            color: color,
            child: e.isBreak
                ? _BreakTile(label: e.label ?? 'Pause')
                : _LessonTile(
              title: e.slot!.matiereNom.isNotEmpty ? e.slot!.matiereNom : 'Matière',
              time: '${_fmtHM(e.start)} - ${_fmtHM(e.end)}',
              room: e.slot!.salle,
              cardColor: color,
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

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
          'Planning du Jour',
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
          : ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _calendarCard(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
            child: Text(
              "Today ${_ymd(_selectedDay)}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
          _content(),
        ],
      ),
    );
  }
}

/* =================== Slot local =================== */

class _Slot {
  final int jourSemaine; // 1..7
  final String debut;
  final String fin;
  final String matiereNom;
  final String? salle;

  _Slot({
    required this.jourSemaine,
    required this.debut,
    required this.fin,
    required this.matiereNom,
    this.salle,
  });

  factory _Slot.fromAny(dynamic j) {
    final m = Map<String, dynamic>.from(j as Map);

    final js = m['jourSemaine'] ?? m['jour_semaine'] ?? m['jour'] ?? m['dow'];
    final jour = js is int ? js : int.tryParse('$js') ?? 1;

    final debut = (m['debut'] ?? m['start'] ?? '').toString();
    final fin = (m['fin'] ?? m['end'] ?? '').toString();

    final mat = (m['matiere_nom'] ??
        m['matiereNom'] ??
        (m['matiere'] is Map ? (m['matiere']['nom'] ?? m['matiere']['name']) : null) ??
        '')
        .toString();

    final salle = (m['salle_code'] ??
        m['salleCode'] ??
        m['salle_nom'] ??
        m['salleNom'] ??
        m['room'])
        ?.toString();

    return _Slot(
      jourSemaine: jour,
      debut: debut,
      fin: fin,
      matiereNom: mat.trim(),
      salle: salle?.trim(),
    );
  }
}

/* =================== Timeline widgets =================== */

class _TimelineEntry {
  final DateTime start, end;
  final _Slot? slot;
  final String? label;
  final bool isBreak;

  _TimelineEntry.slot({required this.start, required this.end, required this.slot})
      : label = null,
        isBreak = false;

  _TimelineEntry.breakRow({required this.start, required this.end, this.label})
      : slot = null,
        isBreak = true;
}

class _TimelineRow extends StatelessWidget {
  final String leftTime;
  final Widget child;
  final Color color;
  final bool isBreak;

  const _TimelineRow({
    required this.leftTime,
    required this.child,
    required this.color,
    this.isBreak = false,
  });

  @override
  Widget build(BuildContext context) {
    final dividerColor = Colors.black12;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 62,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  leftTime,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                const Text("AM", style: TextStyle(fontSize: 10, color: Colors.black38)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(width: 1, height: 74, color: dividerColor),
          const SizedBox(width: 12),
          Expanded(
            child: isBreak
                ? child
                : Container(
              decoration: BoxDecoration(
                color: color.withOpacity(.20),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: color.withOpacity(.55), width: 1),
              ),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  final String title;
  final String time;
  final String? room;
  final Color cardColor;

  const _LessonTile({
    required this.title,
    required this.time,
    required this.cardColor,
    this.room,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 74,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: cardColor.withOpacity(.35),
                shape: BoxShape.circle,
              ),
              // ✅ icône éducation (au lieu du smiley)
              child: const Icon(Icons.school_rounded, size: 24, color: Colors.black54),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 16, color: Colors.black45),
                      const SizedBox(width: 6),
                      Text(time, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      if (room != null && room!.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        const Icon(Icons.meeting_room, size: 16, color: Colors.black45),
                        const SizedBox(width: 4),
                        Text('Salle $room', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      ],
                    ],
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

class _BreakTile extends StatelessWidget {
  final String label;
  const _BreakTile({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 74,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.black12),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 13, color: Colors.black54, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _DayLabel extends StatelessWidget {
  final String text;
  const _DayLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w700),
  );
}
