import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../screens/admin/globalstat.dart';

/// ======== UI CONSTANTS ========
const Color kBorder = Color(0xFFD9D6EE);
const Color kPink = Color(0xFFFF8383);        // 🎯 couleur principale
const Color kPinkBg = Color(0xFFFFE5E5);
typedef FetchMonthFn = Future<Map<String, dynamic>> Function(int year, int month);

class ActivitiesCalendar extends StatefulWidget {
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
  Map<String, dynamic> _days = {};
  bool _loading = true;
  String? _error;
  String _monthName(int m) {
    const months = [
      'Janvier',
      'Février',
      'Mars',
      'Avril',
      'Mai',
      'Juin',
      'Juillet',
      'Août',
      'Septembre',
      'Octobre',
      'Novembre',
      'Décembre',
    ];
    return months[m - 1];
  }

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

  Map<String, dynamic> _normalizeDays(dynamic rawData) {
    final Map<String, dynamic> out = {};

    if (rawData is Map) {
      final rawDays = rawData['days'];
      if (rawDays is Map) {
        for (final entry in rawDays.entries) {
          out[entry.key.toString()] = entry.value;
        }
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const _Card(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return _Card(
        child: Center(child: Text(_error!)),
      );
    }

    /// ✅ ICI ON RECRÉE `items` (CE QUI MANQUAIT)
    final selectedKey =
    _selectedDay != null ? _key(_selectedDay!) : _key(DateTime.now());

    final selDataDyn = _days[selectedKey];
    final List<dynamic> items =
    (selDataDyn is Map && selDataDyn['items'] is List)
        ? (selDataDyn['items'] as List)
        : const <dynamic>[];
    Widget _calendarHeader() {
      final monthLabel =
          "${_monthName(_focusedDay.month)} ${_focusedDay.year}";

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            // ◀️ précédent
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () {
                setState(() {
                  _focusedDay = DateTime(
                    _focusedDay.year,
                    _focusedDay.month - 1,
                  );
                });
                _load(_focusedDay.year, _focusedDay.month);
              },
            ),

            // 🟣 MOIS CENTRÉ
            Expanded(
              child: Center(
                child: Text(
                  monthLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: kPink, // couleur principale
                  ),
                ),
              ),
            ),

            // ▶️ suivant
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () {
                setState(() {
                  _focusedDay = DateTime(
                    _focusedDay.year,
                    _focusedDay.month + 1,
                  );
                });
                _load(_focusedDay.year, _focusedDay.month);
              },
            ),
          ],
        ),
      );
    }

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(title: widget.title),
          const SizedBox(height: 12),
          _calendarHeader(),
          TableCalendar(
            firstDay: DateTime.utc(2000, 1, 1),
            lastDay: DateTime.utc(2100, 12, 31),
            focusedDay: _focusedDay,
            calendarFormat: CalendarFormat.month, // force le mois
            availableCalendarFormats: const {
              CalendarFormat.month: '', // 🔥 empêche l'affichage de "2 weeks"
            },
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            headerVisible: false,

            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },

            onPageChanged: (focusedDay) {
              _focusedDay = focusedDay;
              _load(focusedDay.year, focusedDay.month);
            },

            calendarBuilders: CalendarBuilders(
              defaultBuilder: (_, day, __) {
                final data = _days[_key(day)];
                final hasData = data != null;

                return Container(
                  margin: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: hasData ? kPinkBg : Colors.transparent,
                    border: hasData ? Border.all(color: Color(0xFFFF8383)) : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      "${day.day}",
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                );
              },

              todayBuilder: (_, day, __) => _DayBox(
                day: day,
                bg: kPinkBg,
                border: kPink,
              ),

              selectedBuilder: (_, day, __) => _DayBox(
                day: day,
                bg: kPink,
                textColor: Colors.white,
              ),
            ),
          ),

          if (items.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Schedule',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: kPink,
              ),
            ),
            const SizedBox(height: 8),

            ...items.map((e) {
              final Map it = (e is Map) ? e : const {};
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kBorder),
                ),
                child: ListTile(
                  leading: const Icon(Icons.event,color: Color(0xFFFF8383),
                  ),
                  title: Text(
                    (it['nom'] ?? '-').toString(),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    "${(it['type'] ?? '-')}"
                  ),
                  trailing: it['prix'] != null
                      ? Text(
                    "${it['prix']}",
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFF8383),
                    ),
                  )
                      : null,
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

/* ================= UI COMPONENTS ================= */

class _Header extends StatelessWidget {
  final String title;
  const _Header({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: kPink,
          ),
        ),
        const Spacer(),
        const Icon(Icons.calendar_month, color: kPink),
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
        color: kCardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kBorder),
        boxShadow: const [
          BoxShadow(
            color: kShadow,
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _DayBox extends StatelessWidget {
  final DateTime day;
  final Color bg;
  final Color border;
  final Color textColor;


  const _DayBox({
    required this.day,
    required this.bg,
    this.border = Colors.transparent,
    this.textColor = Colors.black,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          "${day.day}",
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
      ),
    );
  }
}
