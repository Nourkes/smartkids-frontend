import 'package:flutter/material.dart';
import '../../utils/url_fix.dart';
import '../../services/api_client.dart';
import '../../services/emploi_api.dart';
import '../../config/api_config.dart';
import '../../models/emploi_template.dart';
import '../../widgets/edu_top_bar.dart';
import '../../widgets/edu_side_drawer.dart';   // ⬅️ drawer réutilisable

class EducateurDailySchedulePage extends StatefulWidget {
  const EducateurDailySchedulePage({super.key});
  static const route = '/educateur/schedule/daily';

  @override
  State<EducateurDailySchedulePage> createState() =>
      _EducateurDailySchedulePageState();
}

class _EducateurDailySchedulePageState extends State<EducateurDailySchedulePage> {
  late final EmploiApi _api;
  bool _loading = false;
  List<EmploiSlot> _slots = [];

  // palette (couleurs pleines)
  static const _cRed    = Color(0xFFFF8383);
  static const _cYellow = Color(0xFFFFF574);
  static const _cGreen  = Color(0xFFA1D6CB);
  static const _cPurple = Color(0xFFA19AD3);

  Color _alpha(Color c, double a) {
    try { return c.withValues(alpha: a); } catch (_) { return c.withOpacity(a); }
  }

  bool _sameDate(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime _anchor   = DateTime.now();
  DateTime _selected = DateTime.now();

  TextStyle get _semi25 => const TextStyle(fontFamily: 'Inter', fontSize: 25, fontWeight: FontWeight.w600);
  TextStyle get _semi20 => const TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.w600);
  TextStyle get _med19  => const TextStyle(fontFamily: 'Inter', fontSize: 19, fontWeight: FontWeight.w600);

  @override
  void initState() {
    super.initState();
    _api = EmploiApi(ApiClient());
    _loadFor(_selected);
  }

  String _hhmm(String raw) {
    if (raw.isEmpty) return raw;
    final p = raw.split(':');
    if (p.length >= 2) return '${p[0].padLeft(2, '0')}:${p[1].padLeft(2, '0')}';
    return raw.substring(0, raw.length >= 5 ? 5 : raw.length);
  }

  String _ampm(String raw) {
    final parts = raw.split(':');
    final h = int.tryParse(parts.first) ?? 0;
    final m = (parts.length > 1 ? parts[1] : '00').padLeft(2, '0');
    final am = h < 12;
    final h12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '${h12.toString().padLeft(2, '0')}:$m ${am ? "AM" : "PM"}';
  }

  bool _timeLt(String a, String b) => _hhmm(a).compareTo(_hhmm(b)) < 0;
  bool _timeLe(String a, String b) => _hhmm(a).compareTo(_hhmm(b)) <= 0;
  bool _timeGe(String a, String b) => _hhmm(a).compareTo(_hhmm(b)) >= 0;

  String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  DateTime _mondayOf(DateTime d) => d.subtract(Duration(days: d.weekday - DateTime.monday));
  List<DateTime> _weekDays(DateTime anyDay) {
    final start = _mondayOf(anyDay);
    return List.generate(7, (i) => start.add(Duration(days: i)));
  }

  String _monthLabel(DateTime d) => const [
    'january','february','march','april','may','june',
    'july','august','september','october','november','december'
  ][d.month - 1];

  Future<void> _loadFor(DateTime day) async {
    setState(() => _loading = true);
    try {
      if (!ApiConfig.isLoggedIn) {
        await _api.login('admin1@smartkids.tn', 'Admin#2025!');
      }
      final slots = await _api.getMyDaySchedule(date: _ymd(day));
      slots.sort((a, b) => _hhmm(a.debut).compareTo(_hhmm(b.debut)));
      if (!mounted) return;
      setState(() => _slots = slots);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isBreak(EmploiSlot s) {
    final n = (s.matiereNom ?? '').toLowerCase();
    return n.contains('break') || n.contains('pause') || n.contains('récré');
  }

  Widget _headerTitle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          Text("let ‘s become", style: _semi25),
          const SizedBox(height: 2),
          Row(
            children: [
              Text("more ", style: _semi25),
              Text("Productive", style: _semi25.copyWith(color: _cPurple)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _calendarCard() {
    final week = _weekDays(_anchor);
    final monthOfWeek = _monthLabel(_anchor);
    final today = DateTime.now();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints.tightFor(width: 350, height: 197),
        child: Container(
          margin: const EdgeInsets.only(top: 12),
          decoration: const BoxDecoration(
            color: _cPurple,
            borderRadius: BorderRadius.all(Radius.circular(22)),
            boxShadow: [
              BoxShadow(color: Color(0x1A000000), blurRadius: 24, spreadRadius: 2, offset: Offset(0, 12)),
              BoxShadow(color: Color(0x0D000000), blurRadius: 6, offset: Offset(0, 2)),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left, color: Colors.white),
                      onPressed: () {
                        final before = _mondayOf(_anchor).subtract(const Duration(days: 7));
                        final idx = _selected.weekday - 1;
                        final newSelected = before.add(Duration(days: idx));
                        setState(() { _anchor = before; _selected = newSelected; });
                        _loadFor(newSelected);
                      },
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          monthOfWeek,
                          style: _med19.copyWith(color: Colors.white, letterSpacing: .2),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right, color: Colors.white),
                      onPressed: () {
                        final next = _mondayOf(_anchor).add(const Duration(days: 7));
                        final idx = _selected.weekday - 1;
                        final newSelected = next.add(Duration(days: idx));
                        setState(() { _anchor = next; _selected = newSelected; });
                        _loadFor(newSelected);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: const [
                    _DayLabel('mon'), _DayLabel('tue'), _DayLabel('wed'),
                    _DayLabel('thu'), _DayLabel('fri'), _DayLabel('sat'), _DayLabel('sun'),
                  ],
                ),
                const SizedBox(height: 19),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: week.map((d) {
                    final isToday = _sameDate(d, today);
                    return InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () { setState(() => _selected = d); _loadFor(d); },
                      child: Container(
                        width: 30, height: 30, alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isToday ? _cGreen : Colors.transparent,
                        ),
                        child: Text(
                          '${d.day}',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: isToday ? Colors.black87 : Colors.white,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dayTitle() {
    final d = _selected;
    final weekday = [
      'Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'
    ][d.weekday - 1];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      child: Text("$weekday ${d.day}", style: _semi20),
    );
  }

  List<Widget> _buildCondensedTimeline() {
    if (_slots.isEmpty) {
      return const [Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Aucun cours aujourd’hui.')))];
    }

    final List<Widget> items = [];
    final hasBefore = _slots.any((s) => _timeLt(s.debut, '12:00'));
    final hasAfter  = _slots.any((s) => _timeGe(s.debut, '13:00'));

    int insertAfter = -1;
    for (int i = 0; i < _slots.length; i++) {
      final s = _slots[i];
      if (_timeLe(s.fin, '12:00')) insertAfter = i;
    }

    for (int i = 0; i < _slots.length; i++) {
      final s = _slots[i];

      final base   = [_cRed, _cPurple, _cGreen, _cYellow][i % 4];
      final bg     = _alpha(base, .20);
      final border = _alpha(base, .55);

      final start = _hhmm(s.debut);
      final end   = _hhmm(s.fin);
      final startLabel = _ampm(start);
      final avatarUrl = publicUrl(s.matierePhoto);
      final salle = s.salleCode ?? s.salleNom ?? (s.salleId != null ? '#${s.salleId}' : null);

      final isBreak = _isBreak(s);

      items.add(
        _TimelineRow(
          timeLeft: startLabel,
          child: isBreak
              ? const _BreakBar(text: 'Break')
              : _EventPill(
            title: s.matiereNom ?? 'Matière #${s.matiereId}',
            time: '$start - $end',
            room: salle,
            bgColor: bg,
            borderColor: border,
            avatarUrl: avatarUrl,
          ),
        ),
      );
      items.add(const Divider(height: 24, color: Color(0xFFE9E9E9)));

      if (hasBefore && hasAfter && i == insertAfter) {
        items.add(
          _TimelineRow(
            timeLeft: _ampm('12:00'),
            child: const _BreakBar(text: 'Lunch break', withArrows: true),
          ),
        );
        items.add(const Divider(height: 24, color: Color(0xFFE9E9E9)));
      }
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final content = _loading
        ? const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
        : Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: _buildCondensedTimeline()),
    );

    return Scaffold(
      appBar: const EduTopBar(title: 'Emploi du jour'),
      drawer: const EduSideDrawer(),          // ⬅️ Drawer attaché au Scaffold
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _loadFor(_selected),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              _headerTitle(),
              _calendarCard(),
              _dayTitle(),
              content,
            ],
          ),
        ),
      ),
    );
  }
}

/* ======================= Widgets UI ======================= */

class _TimelineRow extends StatelessWidget {
  final String timeLeft;
  final Widget child;
  const _TimelineRow({required this.timeLeft, required this.child});

  @override
  Widget build(BuildContext context) {
    final t = timeLeft.split(' ');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 64,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.first, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w700)),
              Text(t.length > 1 ? t.last : '', style: const TextStyle(fontFamily: 'Inter', fontSize: 11, color: Colors.black45)),
            ],
          ),
        ),
        const SizedBox(
          width: 12,
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(height: 16, child: VerticalDivider(width: 1, color: Color(0xFFDDDDDD))),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

class _EventPill extends StatelessWidget {
  final String title;
  final String time;
  final String? room;
  final Color bgColor;
  final Color borderColor;
  final String avatarUrl;

  const _EventPill({
    required this.title,
    required this.time,
    required this.bgColor,
    required this.borderColor,
    required this.avatarUrl,
    this.room,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 78,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.all(Radius.circular(36)),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        children: [
          const SizedBox(width: 10),
          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.white,
            backgroundImage: avatarUrl.isEmpty ? null : NetworkImage(avatarUrl),
            child: avatarUrl.isEmpty ? const Icon(Icons.person, size: 18) : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 14, color: Colors.black54),
                    const SizedBox(width: 4),
                    Text(time, style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Colors.black54)),
                    if (room != null) ...[
                      const SizedBox(width: 10),
                      const Icon(Icons.meeting_room_outlined, size: 14, color: Colors.black54),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text('Salle $room',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: Colors.black54)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
  }
}

class _BreakBar extends StatelessWidget {
  final String text;
  final bool withArrows;
  const _BreakBar({required this.text, this.withArrows = false});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _HatchBorderPainter(withArrows: withArrows),
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          text,
          style: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _HatchBorderPainter extends CustomPainter {
  _HatchBorderPainter({required this.withArrows});
  final bool withArrows;

  static const Color _border = Color(0xFFE5E5E5);
  static const Color _hatch  = Color(0xFFEDEDED);
  static const Color _accent = _EducateurDailySchedulePageState._cPurple;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14));
    final border = Paint()..color = _border..style = PaintingStyle.stroke..strokeWidth = 1;
    canvas.drawRRect(rrect, border);

    final hatch = Paint()..color = _hatch..strokeWidth = 2;
    const gap = 10.0;
    for (double x = -size.height; x < size.width + size.height; x += gap) {
      final p1 = Offset(x, 0);
      final p2 = Offset(x + size.height, size.height);
      canvas.drawLine(p1, p2, hatch);
    }

    if (withArrows) {
      final y = size.height / 2;
      const margin = 12.0;
      final start = Offset(margin, y);
      final end   = Offset(size.width - margin, y);

      final line = Paint()..color = _accent..strokeWidth = 2.5..style = PaintingStyle.stroke;
      canvas.drawLine(start, end, line);

      const arrow = 6.0;
      final arrowPaint = Paint()..color = _accent..strokeWidth = 2.5..style = PaintingStyle.stroke;
      canvas.drawLine(start, Offset(start.dx + arrow, y - arrow), arrowPaint);
      canvas.drawLine(start, Offset(start.dx + arrow, y + arrow), arrowPaint);
      canvas.drawLine(end, Offset(end.dx - arrow, y - arrow), arrowPaint);
      canvas.drawLine(end, Offset(end.dx - arrow, y + arrow), arrowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HatchBorderPainter old) =>
      old.withArrows != withArrows;
}

class _DayLabel extends StatelessWidget {
  final String text;
  const _DayLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Colors.white70, // lisible sur fond violet
        letterSpacing: .2,
      ),
    );
  }
}

