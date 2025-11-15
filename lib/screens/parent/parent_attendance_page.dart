// lib/screens/parent/parent_attendance_page.dart
import 'package:flutter/material.dart';

import '../../models/parent_child.dart';
import '../../models/child_calendar.dart';
import '../../models/calendar_day.dart';
import '../../services/parent_presence_api.dart';

class ParentAttendancePage extends StatefulWidget {
  const ParentAttendancePage({super.key});
  static const route = '/parent/attendance';

  @override
  State<ParentAttendancePage> createState() => _ParentAttendancePageState();
}

class _ParentAttendancePageState extends State<ParentAttendancePage> {
  final api = ParentPresenceApi();

  bool _loading = true;
  String? _error;

  List<ParentChild> _children = [];
  int? _selectedChildId; // ✅ valeur = enfantId

  late DateTime _month; // 1er jour du mois courant
  ChildCalendar? _calendar;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month, 1);
    _bootstrap();
  }

  String _ym(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _children = await api.myChildren();
      if (_children.isEmpty) {
        setState(() {
          _loading = false;
          _error = "Aucun enfant associé à ce compte.";
        });
        return;
      }
      _selectedChildId = _children.first.id; // ✅ init
      await _loadCalendarFor(_selectedChildId!);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadCalendarFor(int enfantId) async {
    final c = await api.childCalendar(enfantId: enfantId, month: _ym(_month));
    setState(() => _calendar = c);
  }

  Future<void> _prevMonth() async {
    setState(() {
      _month = DateTime(_month.year, _month.month - 1, 1);
      _loading = true;
    });
    await _loadCalendarFor(_selectedChildId!);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _nextMonth() async {
    setState(() {
      _month = DateTime(_month.year, _month.month + 1, 1);
      _loading = true;
    });
    await _loadCalendarFor(_selectedChildId!);
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final cal = _calendar;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Présences'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading || _selectedChildId == null
                ? null
                : () async {
              setState(() => _loading = true);
              await _loadCalendarFor(_selectedChildId!);
              if (mounted) setState(() => _loading = false);
            },
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(_error!, textAlign: TextAlign.center),
        ),
      )
          : cal == null
          ? const SizedBox.shrink()
          : RefreshIndicator(
        onRefresh: () => _loadCalendarFor(_selectedChildId!),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _childSelector(),
            const SizedBox(height: 8),
            _monthHeader(cal),
            const SizedBox(height: 8),
            _weekdayHeader(),
            const SizedBox(height: 6),
            _calendarGrid(cal),
            const SizedBox(height: 16),
            _legend(cal),
          ],
        ),
      ),
    );
  }

  /* ----------------------- widgets ----------------------- */

  Widget _childSelector() {
    String _labelFor(ParentChild c) {
      if (c.nomComplet.isEmpty) return 'Enfant ${c.id}';
      return c.classeNom == null ? c.nomComplet : '${c.nomComplet} — ${c.classeNom}';
    }

    return Row(
      children: [
        const Icon(Icons.child_care, color: Colors.black54),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedChildId, // ✅ enfantId
              isExpanded: true,
              items: _children
                  .map((c) => DropdownMenuItem<int>(
                value: c.id,
                child: Text(_labelFor(c)),
              ))
                  .toList(),
              onChanged: (id) async {
                if (id == null) return;
                setState(() {
                  _selectedChildId = id;
                  _loading = true;
                });
                await _loadCalendarFor(id);
                if (mounted) setState(() => _loading = false);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _monthHeader(ChildCalendar cal) {
    return Row(
      children: [
        IconButton(icon: const Icon(Icons.chevron_left), onPressed: _prevMonth),
        Expanded(
          child: Column(
            children: [
              Text(
                cal.monthLabel.isNotEmpty
                    ? cal.monthLabel[0].toUpperCase() + cal.monthLabel.substring(1)
                    : _ym(_month),
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              Text('${_month.year}', style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ),
        IconButton(icon: const Icon(Icons.chevron_right), onPressed: _nextMonth),
      ],
    );
  }

  Widget _weekdayHeader() {
    const names = ['L', 'M', 'M', 'J', 'V', 'S', 'D']; // lundi first
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: names
          .map((n) => Expanded(
        child: Center(
          child: Text(n, style: const TextStyle(color: Colors.black54)),
        ),
      ))
          .toList(),
    );
  }

  Widget _calendarGrid(ChildCalendar cal) {
    final first = DateTime(_month.year, _month.month, 1);
    final firstWeekday = (first.weekday + 6) % 7; // Lundi=0..Dimanche=6

    final items = <Widget>[];
    for (int i = 0; i < firstWeekday; i++) {
      items.add(const SizedBox.shrink());
    }
    for (final d in cal.days) {
      items.add(_dayCell(d));
    }
    while (items.length % 7 != 0) {
      items.add(const SizedBox.shrink());
    }

    return GridView.count(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      crossAxisCount: 7,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: items,
    );
  }

  Color _colorFor(CalendarDay d) {
    if (d.status == 'present') return const Color(0xFFD5F3EA); // vert pâle
    if (d.status == 'absent') return const Color(0xFFFFD6DB); // rouge pâle
    if (d.weekend) return const Color(0xFFFFF2BF); // jaune pâle
    return const Color(0xFFEDEDED); // sans saisie
  }

  Color _textColorFor(CalendarDay d) {
    if (d.status == 'absent') return const Color(0xFFB00020);
    return Colors.black87;
  }

  Widget _dayCell(CalendarDay d) {
    return Container(
      decoration: BoxDecoration(
        color: _colorFor(d),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(4),
      child: Text(
        '${int.tryParse(d.day) ?? 0}',
        style: TextStyle(fontWeight: FontWeight.w600, color: _textColorFor(d)),
      ),
    );
  }

  Widget _legend(ChildCalendar cal) {
    Widget chip(Color bg, String text) => Expanded(
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );

    return Column(
      children: [
        Row(
          children: [
            chip(const Color(0xFFFFD6DB), '${cal.absentDays}  Absent'),
            const SizedBox(width: 8),
            chip(const Color(0xFFD5F3EA), '${cal.presentDays}  Present'),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            chip(const Color(0xFFFFF2BF), 'Weekend & holiday'),
            const SizedBox(width: 8),
            chip(const Color(0xFFEDEDED), 'No record'),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Taux de présence : ${cal.presenceRate.toStringAsFixed(1)}%',
          style: const TextStyle(color: Colors.black54),
        ),
      ],
    );
  }
}
