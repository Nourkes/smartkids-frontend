// lib/widgets/activities_calendar.dart
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

typedef FetchMonthFn = Future<Map<String, dynamic>> Function(int year, int month);

class ActivitiesCalendar extends StatefulWidget {
  /// fetchMonth doit renvoyer:
  /// { success:true, data:{ days:{ 'YYYY-MM-DD': { total, by_type:{type:count}, items:[...] } } } }
  final FetchMonthFn fetchMonth;
  final String title;

  const ActivitiesCalendar({
    super.key,
    required this.fetchMonth,
    this.title = 'Calendar',
  });

  @override
  State<ActivitiesCalendar> createState() => _ActivitiesCalendarState();
}

class _ActivitiesCalendarState extends State<ActivitiesCalendar> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<String, dynamic> _days = {}; // "YYYY-MM-DD" -> résumé
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(_focusedDay.year, _focusedDay.month);
  }

  String _key(DateTime d) =>
      "${d.year.toString().padLeft(4, '0')}-"
          "${d.month.toString().padLeft(2, '0')}-"
          "${d.day.toString().padLeft(2, '0')}";

  Future<void> _load(int year, int month) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final json = await widget.fetchMonth(year, month);
      if (json['success'] != true) {
        throw Exception('Réponse invalide');
      }

      final rawData = json['data'];
      final days = _normalizeDays(rawData);

      setState(() {
        _days = days;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Erreur chargement calendrier: $e';
        _loading = false;
      });
    }
  }

  /// Accepte:
  ///  - { days: { 'YYYY-MM-DD': {...} } }
  ///  - { days: [ {date:'YYYY-MM-DD', ...}, ... ] }
  ///  - [ {date:'YYYY-MM-DD', ...}, ... ]
  Map<String, dynamic> _normalizeDays(dynamic rawData) {
    final Map<String, dynamic> out = {};

    if (rawData is Map) {
      final rawDays = rawData['days'];
      if (rawDays is Map) {
        // Copie en Map<String,dynamic>
        for (final entry in rawDays.entries) {
          out[entry.key.toString()] = entry.value;
        }
      } else if (rawDays is List) {
        for (final e in rawDays) {
          if (e is Map) {
            final d = (e['date'] ?? e['date_activite'] ?? e['d'])?.toString();
            if (d != null) out[d] = e;
          }
        }
      }
    } else if (rawData is List) {
      for (final e in rawData) {
        if (e is Map) {
          final d = (e['date'] ?? e['date_activite'] ?? e['d'])?.toString();
          if (d != null) out[d] = e;
        }
      }
    }

    return out;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            _Header(title: 'Calendar'),
            SizedBox(height: 12),
            Center(child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            )),
          ],
        ),
      );
    }

    if (_error != null) {
      return _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Header(title: widget.title),
            const SizedBox(height: 12),
            Center(
              child: Column(
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _load(_focusedDay.year, _focusedDay.month),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final selectedKey =
    _selectedDay != null ? _key(_selectedDay!) : _key(DateTime.now());

    final selDataDyn = _days[selectedKey];
    final List<dynamic> items = (selDataDyn is Map && selDataDyn['items'] is List)
        ? (selDataDyn['items'] as List)
        : const <dynamic>[];

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(title: widget.title),
          const SizedBox(height: 8),

          TableCalendar(
            firstDay: DateTime.utc(2000, 1, 1),
            lastDay: DateTime.utc(2100, 12, 31),
            focusedDay: _focusedDay,
            calendarFormat: CalendarFormat.month,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay  = focusedDay;
              });
            },
            onPageChanged: (focusedDay) {
              _focusedDay = focusedDay;
              _load(focusedDay.year, focusedDay.month);
            },

            calendarBuilders: CalendarBuilders(
              defaultBuilder: (context, day, focusedDay) {
                final k = _key(day);
                final entry = _days[k];

                final Map data =
                (entry is Map) ? entry : const <String, dynamic>{};

                final int total = (data['total'] is num)
                    ? (data['total'] as num).toInt()
                    : 0;

                final Map byTypeAny =
                (data['by_type'] is Map) ? data['by_type'] as Map : const {};

                final Map<String, int> byType = {
                  for (final e in byTypeAny.entries)
                    e.key.toString():
                    (e.value is num) ? (e.value as num).toInt() : 0
                };

                return Container(
                  margin: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: total > 0
                        ? const Color(0x33A19AD3)  // halo violet
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Center(
                          child: Text(
                            "${day.day}",
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      if (data.isNotEmpty)
                        Positioned(
                          bottom: 6,
                          left: 6,
                          right: 6,
                          child: _TypePills(byType: byType, total: total),
                        ),
                    ],
                  ),
                );
              },

              todayBuilder: (context, day, _) => Container(
                margin: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0x33FFF574), // halo jaune
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text("${day.day}",
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),

              selectedBuilder: (context, day, _) => Container(
                margin: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFA1D6CB), // vert sélection
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text("${day.day}",
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ),

          if (items.isNotEmpty) const SizedBox(height: 12),
          if (items.isNotEmpty)
            const Text('Schedule',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),

          ...items.map((e) {
            final Map it = (e is Map) ? e : const {};
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text((it['nom'] ?? '-') .toString()),
                subtitle: Text(
                  "${(it['type'] ?? '-')}"
                      "  •  ${(it['start'] ?? '--:--')}"
                      "–${(it['end'] ?? '--:--')}",
                ),
                trailing: (it['prix'] != null) ? Text("${it['prix']}") : null,
              ),
            );
          }),
        ],
      ),
    );
  }
}

/* ======= Petits widgets internes ======= */

class _Header extends StatelessWidget {
  final String title;
  const _Header({required this.title});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const Spacer(),
        const Icon(Icons.more_horiz, color: Colors.black38),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8FA),
        borderRadius: BorderRadius.circular(18),
      ),
      child: child,
    );
  }
}

/// Pastilles par type (“musique (2)”, “sport (1)”).
class _TypePills extends StatelessWidget {
  final Map<String, int> byType;
  final int total;
  const _TypePills({required this.byType, required this.total});

  Color _colorFor(String t) {
    final h = t.hashCode & 0xFFFFFF;
    return Color(0xFF000000 | (h & 0x007FFF)).withOpacity(0.15);
  }

  @override
  Widget build(BuildContext context) {
    final entries = byType.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (entries.isEmpty) {
      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 2))],
          ),
          child: Text("$total",
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
        ),
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 4,
      children: [
        for (final e in entries.take(3))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: _colorFor(e.key),
              borderRadius: BorderRadius.circular(999),
              boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 2))],
            ),
            child: Text(
              "${e.key} (${e.value})",
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }
}
