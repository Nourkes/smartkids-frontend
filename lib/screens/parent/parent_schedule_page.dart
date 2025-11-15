import 'package:flutter/material.dart';

import '../../services/api_client.dart';
import '../../services/emploi_api.dart';
import '../../config/api_config.dart';

import '../../models/parent_model.dart';           // EnfantSummary
import '../../models/emploi_template.dart';        // EmploiSlot

/// Arguments pour ouvrir la page via pushNamed
class ParentScheduleArgs {
  final List<EnfantSummary> enfants;
  final EnfantSummary initialChild;
  const ParentScheduleArgs({required this.enfants, required this.initialChild});
}

class ParentSchedulePage extends StatefulWidget {
  const ParentSchedulePage({
    super.key,
    required this.enfants,
    this.initialChild,
  });

  static const route = '/parent/schedule';

  final List<EnfantSummary> enfants;
  final EnfantSummary? initialChild;

  @override
  State<ParentSchedulePage> createState() => _ParentSchedulePageState();
}

class _ParentSchedulePageState extends State<ParentSchedulePage> {
  late final EmploiApi _api;

  EnfantSummary? _selectedChild;
  DateTime _selectedDay = DateTime.now();
  bool _loading = false;
  List<EmploiSlot> _slots = [];

  // palette légère
  static const _cPurple = Color(0xFFA19AD3);
  static const _cGreen  = Color(0xFFA1D6CB);
  static const _cRed    = Color(0xFFFF8383);
  static const _cYellow = Color(0xFFFFF574);

  bool _sameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  void initState() {
    super.initState();
    _api = EmploiApi(ApiClient());

    if (widget.enfants.isEmpty) {
      _selectedChild = null;
    } else {
      _selectedChild = widget.initialChild ??
          widget.enfants.firstWhere(
                (e) => e.classeId != null,
            orElse: () => widget.enfants.first,
          );
    }

    _load();
  }

  String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _hhmm(String raw) {
    if (raw.isEmpty) return raw;
    final p = raw.split(':');
    if (p.length >= 2) return '${p[0].padLeft(2, '0')}:${p[1].padLeft(2, '0')}';
    return raw.substring(0, raw.length >= 5 ? 5 : raw.length);
  }

  // === helpers timeline ===
  DateTime _timeOnDay(DateTime day, String hhmm) {
    final p = hhmm.split(':');
    final h = int.tryParse(p[0]) ?? 0;
    final m = int.tryParse(p.length > 1 ? p[1] : '0') ?? 0;
    return DateTime(day.year, day.month, day.day, h, m);
  }

  String _fmtHM(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    final child = _selectedChild;
    if (child == null || child.classeId == null) {
      setState(() => _slots = []);
      return;
    }

    setState(() => _loading = true);
    try {
      if (!ApiConfig.isLoggedIn) {
        await _api.login('admin1@smartkids.tn', 'Admin#2025!');
      }

      // Template actif de la classe de l’enfant
      final tpl = await _api.getActiveTemplateForClass(child.classeId!);

      // Slots du jour courant (1=lun..7=dim)
      final dow = _selectedDay.weekday;
      final filtered = tpl.slots.where((s) => s.jourSemaine == dow).toList()
        ..sort((a, b) => _hhmm(a.debut).compareTo(_hhmm(b.debut)));

      if (!mounted) return;
      setState(() => _slots = filtered);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ---------------- UI ----------------

  Widget _childSelector() {
    final items = widget.enfants
        .map((e) => DropdownMenuItem<EnfantSummary>(
      value: e,
      child: Text(e.nomComplet, overflow: TextOverflow.ellipsis),
    ))
        .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          const Icon(Icons.family_restroom, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<EnfantSummary>(
                isExpanded: true,
                value: _selectedChild,
                items: items,
                hint: const Text('Choisir un enfant'),
                onChanged: (v) {
                  setState(() => _selectedChild = v);
                  _load();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendarCard() {
    // semaine centrée sur _selectedDay (lun..dim)
    final monday =
    _selectedDay.subtract(Duration(days: _selectedDay.weekday - 1));
    final days = List.generate(7, (i) => monday.add(Duration(days: i)));
    final monthLabel = [
      'january',
      'february',
      'march',
      'april',
      'may',
      'june',
      'july',
      'august',
      'september',
      'october',
      'november',
      'december'
    ][_selectedDay.month - 1];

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
                // mois + flèches
                Row(
                  children: [
                    IconButton(
                      icon:
                      const Icon(Icons.chevron_left, color: Colors.white),
                      onPressed: () {
                        final previousWeek =
                        _selectedDay.subtract(const Duration(days: 7));
                        setState(() => _selectedDay = previousWeek);
                        _load();
                      },
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          monthLabel,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon:
                      const Icon(Icons.chevron_right, color: Colors.white),
                      onPressed: () {
                        final nextWeek =
                        _selectedDay.add(const Duration(days: 7));
                        setState(() => _selectedDay = nextWeek);
                        _load();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // jours (labels)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: const [
                    _DayLabel('fri'),
                    _DayLabel('sat'),
                    _DayLabel('sun'),
                    _DayLabel('mon'),
                    _DayLabel('tue'),
                    _DayLabel('wed'),
                    _DayLabel('thu'),
                  ],
                ),
                const SizedBox(height: 19),
                // dates
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: days.map((d) {
                    final isSelected = _sameDate(d, _selectedDay);
                    return InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        setState(() => _selectedDay = d);
                        _load();
                      },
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
                            fontFamily: 'Inter',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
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

  Widget _content() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_selectedChild == null) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text("Aucun enfant trouvé pour ce parent."),
      );
    }
    if (_selectedChild!.classeId == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          "L’enfant ${_selectedChild!.nomComplet} n’est pas encore affecté à une classe.",
        ),
      );
    }
    if (_slots.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text("Aucun cours ce jour."),
      );
    }

    // Ordonne + fabrique la liste des entrées (cours + breaks)
    final sorted = [..._slots]
      ..sort((a, b) => _hhmm(a.debut).compareTo(_hhmm(b.debut)));

    final entries = <_TimelineEntry>[];
    DateTime? lastEnd;
    for (final s in sorted) {
      final start = _timeOnDay(_selectedDay, s.debut);
      final end = _timeOnDay(_selectedDay, s.fin);

      if (lastEnd != null && start.isAfter(lastEnd)) {
        entries.add(_TimelineEntry.breakRow(
          start: lastEnd!,
          end: start,
          label: "Break",
        ));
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
                ? _BreakTile(label: e.label ?? 'Break')
                : _LessonTile(
              title: e.slot!.matiereNom ?? 'Matière #${e.slot!.matiereId}',
              time: '${_fmtHM(e.start)} - ${_fmtHM(e.end)}',
              room: e.slot!.salleCode ?? e.slot!.salleNom,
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
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                "Parents schedule",
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            _childSelector(),
            _calendarCard(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: Text(
                "Today ${_ymd(_selectedDay)}",
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _content(),
          ],
        ),
      ),
    );
  }
}

/* ======== widgets & modèles internes ======== */

class _TimelineEntry {
  final DateTime start, end;
  final EmploiSlot? slot;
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
          // Heure à gauche
          SizedBox(
            width: 62,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  leftTime,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  "AM",
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    color: Colors.black38,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Ligne verticale
          Container(width: 1, height: 74, color: dividerColor),
          const SizedBox(width: 12),

          // Carte (colorisée par le parent si cours)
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
            // mini avatar circulaire
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: cardColor.withOpacity(.35),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.emoji_emotions, size: 26, color: Colors.black54),
            ),
            const SizedBox(width: 12),

            // texte
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 16, color: Colors.black45),
                      const SizedBox(width: 6),
                      Text(
                        time,
                        style: const TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                      if (room != null && room!.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        const Icon(Icons.meeting_room, size: 16, color: Colors.black45),
                        const SizedBox(width: 4),
                        Text('Salle ${room!}',
                            style: const TextStyle(fontSize: 12, color: Colors.black54)),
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
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          color: Colors.black54,
          fontWeight: FontWeight.w600,
        ),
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
    style: const TextStyle(
      fontFamily: 'Inter',
      fontSize: 12,
      color: Colors.white70,
      fontWeight: FontWeight.w600,
    ),
  );
}
