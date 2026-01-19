import 'package:flutter/material.dart';

import '../../models/child_min.dart';
import '../../models/parent_child.dart';
import '../../models/child_calendar.dart';
import '../../models/calendar_day.dart';
import '../../services/parent_presence_api.dart';
import '../../theme/app_colors.dart';
import '../../widgets/child_picker_sheet.dart';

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
  int? _selectedChildId;

  late DateTime _month;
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
        _error = "Aucun enfant associé à ce compte.";
        return;
      }
      _selectedChildId = _children.first.id;
      await _loadCalendarFor(_selectedChildId!);
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadCalendarFor(int enfantId) async {
    final c = await api.childCalendar(
      enfantId: enfantId,
      month: _ym(_month),
    );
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
          'Présences',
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
        onRefresh: () =>
            _loadCalendarFor(_selectedChildId!),
        child: ListView(
          padding:
          const EdgeInsets.fromLTRB(16, 12, 16, 24),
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
    final current =
    _children.firstWhere((c) => c.id == _selectedChildId);

    return InkWell(
      onTap: () async {
        final selected = await showChildPickerBottomSheet(
          context: context,
          children: _children
              .map(
                (c) => ChildMin(
              id: c.id!,
              name: c.nomComplet,
              classeId: null,
              classeName: null,
            ),
          )
              .toList(),
          selectedId: _selectedChildId,
        );

        if (selected == null) return;

        setState(() {
          _selectedChildId = selected.id;
          _loading = true;
        });

        await _loadCalendarFor(selected.id!);
        if (mounted) setState(() => _loading = false);
      },
      child: Row(
        children: [
          Image.asset(
            'assets/icons/enfant.png',
            width: 24,
            height: 24,
            color: AppColors.lavender,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              current.nomComplet.isNotEmpty
                  ? current.nomComplet
                  : 'Enfant ${current.id}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.lavender,
          ),
        ],
      ),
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
                    ? cal.monthLabel[0].toUpperCase() +
                    cal.monthLabel.substring(1)
                    : _ym(_month),
                style:
                const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              Text('${_month.year}',
                  style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ),
        IconButton(icon: const Icon(Icons.chevron_right), onPressed: _nextMonth),
      ],
    );
  }

  Widget _weekdayHeader() {
    const names = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
    return Row(
      children: names
          .map((n) => Expanded(
        child: Center(
          child:
          Text(n, style: const TextStyle(color: Colors.black54)),
        ),
      ))
          .toList(),
    );
  }

  Widget _calendarGrid(ChildCalendar cal) {
    final first = DateTime(_month.year, _month.month, 1);
    final firstWeekday = (first.weekday + 6) % 7;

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
    if (d.status == 'present') return const Color(0xFFD5F3EA);
    if (d.status == 'absent') return const Color(0xFFFFD6DB);
    if (d.weekend) return const Color(0xFFFFF2BF);
    return const Color(0xFFEDEDED);
  }

  Widget _dayCell(CalendarDay d) {
    return Container(
      decoration: BoxDecoration(
        color: _colorFor(d),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        d.day,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _legend(ChildCalendar cal) {
    Widget chip({
      required Color bg,
      required Color border,
      required String number,
      required String label,
      int flex = 1,
    }) =>
        Expanded(
          flex: flex,
          child: Container(
            height: 70, // ⬅️ PLUS DE HAUTEUR
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: border, width: 1.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  number,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );

    return Column(
      children: [
        Row(
          children: [
            chip(
              bg: const Color(0xFFFFD6DB),
              border: const Color(0xFFFFA5AF),
              number: '${cal.absentDays}',
              label: 'Absent',
            ),
            const SizedBox(width: 10),
            chip(
              bg: const Color(0xFFD5F3EA),
              border: const Color(0xFF9ADFCC),
              number: '${cal.presentDays}',
              label: 'Present',
            ),
            const SizedBox(width: 10),
            chip(
              bg: const Color(0xFFFFF2BF),
              border: const Color(0xFFFFE08A),
              number: '7', // ou laisse vide si tu veux
              label: 'Weekend & holiday',
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Taux de présence : ${cal.presenceRate.toStringAsFixed(1)}%',
          style: const TextStyle(color: Colors.black54),
        ),
      ],
    );
  }



}
