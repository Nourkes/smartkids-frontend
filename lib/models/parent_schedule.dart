import 'package:flutter/material.dart';

import '../../utils/url_fix.dart';                 // publicUrl()
import '../../services/api_client.dart';
import '../../services/emploi_api.dart';
import '../../config/api_config.dart';

import '../../models/parent_model.dart';           // EnfantSummary
import '../../models/emploi_template.dart';        // EmploiSlot

/// Arguments passés via pushNamed
class ParentScheduleArgs {
  final List<EnfantSummary> enfants;
  final EnfantSummary initialChild;
  const ParentScheduleArgs({required this.enfants, required this.initialChild});
}

class ParentSchedulePage extends StatefulWidget {
  const ParentSchedulePage({
    super.key,
    required this.enfants,
    this.initialChild, // <<< AJOUT: enfant initial optionnel
  });

  /// <<< AJOUT: route statique utilisée dans pushNamed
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

  Future<void> _load() async {
    final child = _selectedChild;
    if (child == null || child.classeId == null) {
      setState(() => _slots = []);
      return;
    }

    setState(() => _loading = true);
    try {
      if (!ApiConfig.isLoggedIn) {
        // dev fallback
        await _api.login('admin1@smartkids.tn', 'Admin#2025!');
      }

      // Template actif de la classe de l’enfant
      final tpl = await _api.getActiveTemplateForClass(child.classeId!);

      // Slots du jour sélectionné
      final dow = _selectedDay.weekday; // 1..7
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
                value: _selectedChild,           // peut être null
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
    final monday = _selectedDay.subtract(Duration(days: _selectedDay.weekday - 1));
    final days = List.generate(7, (i) => monday.add(Duration(days: i)));
    final monthLabel = [
      'january','february','march','april','may','june',
      'july','august','september','october','november','december'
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
                // mois + fleches
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left, color: Colors.white),
                      onPressed: () {
                        final previousWeek = _selectedDay.subtract(const Duration(days: 7));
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
                      icon: const Icon(Icons.chevron_right, color: Colors.white),
                      onPressed: () {
                        final nextWeek = _selectedDay.add(const Duration(days: 7));
                        setState(() => _selectedDay = nextWeek);
                        _load();
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                // jours (labels) selon le mock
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

    final colors = [_cRed, _cYellow, _cGreen, _cPurple];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: LayoutBuilder(
        builder: (_, c) {
          final cardWidth = (c.maxWidth - 12) / 2;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: List.generate(_slots.length, (i) {
              final s = _slots[i];
              final color = colors[i % colors.length];
              final time = '${_hhmm(s.debut)} - ${_hhmm(s.fin)}';
              return _ParentSlotTile(
                width: cardWidth,
                color: color,
                time: time,
                matiere: s.matiereNom ?? 'Matière #${s.matiereId}',
                salle: s.salleCode ?? s.salleNom,
                photo: s.matierePhoto, // peut être "/storage/..." ou null
              );
            }),
          );
        },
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

class _ParentSlotTile extends StatelessWidget {
  const _ParentSlotTile({
    required this.width,
    required this.color,
    required this.time,
    required this.matiere,
    this.salle,
    this.photo,
  });

  final double width;
  final Color color;
  final String time;
  final String matiere;
  final String? salle;
  final String? photo;

  @override
  Widget build(BuildContext context) {
    final bg = color.withOpacity(.20);
    final border = color.withOpacity(.55);
    final photoUrl = publicUrl(photo);

    return Container(
      width: width,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(time,
              style: const TextStyle(
                  fontFamily: 'Inter', fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 6),
          Text(
            matiere,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w600),
          ),
          if (salle != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('Salle $salle',
                  style: const TextStyle(
                      fontFamily: 'Inter', fontSize: 12, color: Colors.black54)),
            ),
          const SizedBox(height: 10),
          if (photoUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  photoUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
        ],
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
