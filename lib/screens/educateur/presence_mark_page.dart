// lib/screens/educateur/presence_mark_page.dart
import 'package:flutter/material.dart';
import '../../models/classe.dart';
import '../../models/enfant.dart';
import '../../services/presence_api.dart';
import '../../widgets/edu_top_bar.dart';
import '../../widgets/edu_side_drawer.dart';

class PresenceMarkPage extends StatefulWidget {
  const PresenceMarkPage({super.key});
  static const route = '/educateur/presences';

  @override
  State<PresenceMarkPage> createState() => _PresenceMarkPageState();
}

class _PresenceMarkPageState extends State<PresenceMarkPage> {
  final _api = PresenceApi();
  bool _loading = true;
  bool _sending = false;

  List<Classe> _classes = [];
  Classe? _selected;
  List<Enfant> _eleves = [];
  final Map<int, bool> _absent = {}; // enfantId -> absent?

  // Palette
  static const cRed   = Color(0xFFFF8383);
  static const cGreen = Color(0xFFA1D6CB);
  static const cMauve = Color(0xFFA19AD3);

  Color _a(Color c, double a) {
    try { return c.withValues(alpha: a); } catch (_) { return c.withOpacity(a); }
  }

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    setState(() => _loading = true);
    try {
      final cls = await _api.mesClasses();
      _classes = cls;
      if (_classes.isNotEmpty) {
        _selected = _classes.first;
        await _loadEleves();
      }
    } catch (e) {
      _toast('Erreur: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadEleves() async {
    if (_selected?.id == null) return;
    setState(() => _loading = true);
    try {
      final list = await _api.enfantsDeClasse(_selected!.id!);
      _eleves = list;
      _absent
        ..clear()
        ..addEntries(list.where((e) => e.id != null).map((e) => MapEntry(e.id!, false)));
    } catch (e) {
      _toast('Erreur: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _publier() async {
    if (_selected?.id == null) return;
    setState(() => _sending = true);
    try {
      final presences = _eleves
          .where((e) => e.id != null)
          .map((e) => {
        'enfant_id': e.id,
        'present': !(_absent[e.id!] ?? false),
      })
          .toList();

      await _api.publier(
        classeId: _selected!.id!,
        date: DateTime.now(),
        presences: presences,
      );
      _toast('Présence publiée ✔');
    } catch (e) {
      _toast('Échec publication: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    // Compteurs pour la carte de stats
    final total = _eleves.length;
    final absents = _absent.values.where((v) => v == true).length;
    final presents = total - absents;

    return Scaffold(
      appBar: const EduTopBar(title: 'Présences'),
      drawer: const EduSideDrawer(),
      backgroundColor: Colors.white,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // ── Sélecteur de classe moderne (pill + bottom sheet) ───────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: _ClassSelector(
              label: 'Classe',
              valueText: _selected == null
                  ? 'Sélectionner'
                  : (_selected!.nom ?? 'Classe ${_selected!.id} (${_selected!.niveau})'),
              accent: cMauve,
              onTap: () async {
                final picked = await showModalBottomSheet<Classe>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  backgroundColor: Colors.white,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                  ),
                  builder: (_) => _ClassPickerSheet(
                    classes: _classes,
                    selected: _selected,
                    mauve: cMauve,
                    green: cGreen,
                  ),
                );
                if (picked != null && picked != _selected) {
                  setState(() => _selected = picked);
                  await _loadEleves();
                }
              },
            ),
          ),

          // ── Carte récap moderne (palette imposée) ───────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: _PresenceStatsCard(
              total: total,
              presents: presents,
              absents: absents,
            ),
          ),

          // ── Liste élèves ────────────────────────────────────────────────
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              itemCount: _eleves.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final e = _eleves[i];
                final id = e.id ?? -i;
                final isAbsent = _absent[id] ?? false;

                return InkWell(
                  onTap: () => setState(() => _absent[id] = !isAbsent),
                  borderRadius: BorderRadius.circular(18),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isAbsent ? _a(cRed, .55) : _a(cGreen, .55),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(.05),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: isAbsent ? _a(cRed, .18) : _a(cGreen, .25),
                          child: Icon(
                            Icons.person,
                            color: isAbsent ? cRed : const Color(0xFF0B756F),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${e.prenom} ${e.nom}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isAbsent ? _a(cRed, .10) : _a(cGreen, .25),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  isAbsent ? 'Absent' : 'Présent',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: .2,
                                    color: isAbsent ? cRed : const Color(0xFF0B756F),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Switch circulaire simple (Checkbox pour compatibilité)
                        Checkbox(
                          value: isAbsent,
                          onChanged: (v) => setState(() => _absent[id] = v ?? false),
                          shape: const CircleBorder(),
                          side: BorderSide(color: _a(cMauve, .55)),
                          activeColor: cRed,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // ── Bouton publier ──────────────────────────────────────────────
          SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: cMauve,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  shadowColor: cMauve.withOpacity(.35),
                  elevation: 3,
                ),
                onPressed: _sending ? null : _publier,
                child: _sending
                    ? const SizedBox(
                  width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
                    : const Text('Publier la présence',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/* ───────────────────────── Widgets UI ───────────────────────── */

/// Sélecteur compact (chip/pill) qui ouvre un bottom sheet de sélection.
class _ClassSelector extends StatelessWidget {
  const _ClassSelector({
    required this.label,
    required this.valueText,
    required this.onTap,
    required this.accent,
  });

  final String label;
  final String valueText;
  final VoidCallback onTap;
  final Color accent;

  Color _a(Color c, double a) {
    try { return c.withValues(alpha: a); } catch (_) { return c.withOpacity(a); }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _a(accent, .35)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(.04),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 34, height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _a(accent, .20),
                border: Border.all(color: _a(accent, .40)),
              ),
              child: Icon(Icons.class_, color: accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                        letterSpacing: .2,
                      )),
                  const SizedBox(height: 2),
                  Text(valueText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      )),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 24),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet de sélection : recherche + liste + coche.
class _ClassPickerSheet extends StatefulWidget {
  const _ClassPickerSheet({
    required this.classes,
    required this.selected,
    required this.mauve,
    required this.green,
  });

  final List<Classe> classes;
  final Classe? selected;
  final Color mauve;
  final Color green;

  @override
  State<_ClassPickerSheet> createState() => _ClassPickerSheetState();
}

class _ClassPickerSheetState extends State<_ClassPickerSheet> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final list = widget.classes.where((c) {
      if (q.trim().isEmpty) return true;
      final hay = '${c.nom ?? ''} ${c.niveau ?? ''}'.toLowerCase();
      return hay.contains(q.toLowerCase());
    }).toList();

    Color _a(Color c, double a) {
      try { return c.withValues(alpha: a); } catch (_) { return c.withOpacity(a); }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42, height: 4,
            decoration: BoxDecoration(
              color: Colors.black12, borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('Choisir une classe',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            onChanged: (v) => setState(() => q = v),
            decoration: InputDecoration(
              hintText: 'Rechercher (nom, niveau…)…',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.black12.withOpacity(.05)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.black12.withOpacity(.05)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: widget.mauve, width: 1),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: list.isEmpty
                ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Text('Aucune classe.'),
            )
                : ListView.separated(
              shrinkWrap: true,
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final c = list[i];
                final isSel = widget.selected?.id == c.id;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.pop(context, c),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSel ? _a(widget.green, .18) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSel ? _a(widget.green, .55) : _a(widget.mauve, .25),
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: isSel ? _a(widget.green, .30) : _a(widget.mauve, .20),
                          child: Icon(Icons.class_,
                              color: isSel ? const Color(0xFF0B756F) : widget.mauve),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.nom ?? 'Classe ${c.id}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800, fontSize: 15)),
                              if (c.niveau != null)
                                Text('Niveau ${c.niveau}',
                                    style: const TextStyle(
                                        color: Colors.black54, fontSize: 12)),
                            ],
                          ),
                        ),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 150),
                          child: isSel
                              ? Icon(Icons.check_circle,
                              key: const ValueKey('on'),
                              color: const Color(0xFF0B756F))
                              : Icon(Icons.radio_button_unchecked,
                              key: const ValueKey('off'),
                              color: Colors.black26),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/* ── Carte récap (palette FF8383 / A1D6CB / A19AD3) ── */

class _PresenceStatsCard extends StatelessWidget {
  const _PresenceStatsCard({
    required this.total,
    required this.presents,
    required this.absents,
  });

  final int total;
  final int presents;
  final int absents;

  static const cRed   = Color(0xFFFF8383);
  static const cGreen = Color(0xFFA1D6CB);
  static const cMauve = Color(0xFFA19AD3);

  Color _a(Color c, double a) {
    try { return c.withValues(alpha: a); } catch (_) { return c.withOpacity(a); }
  }

  @override
  Widget build(BuildContext context) {
    Widget tile({required IconData icon, required String label, required int value, required Color color}) {
      return Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _a(color, .12),
                border: Border.all(color: _a(color, .35)),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 8),
            Text('$value', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }

    Widget sep() => SizedBox(
      width: 1,
      height: 48,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black12.withOpacity(0.00),
              Colors.black12.withOpacity(0.28),
              Colors.black12.withOpacity(0.00),
            ],
          ),
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF7F4FF), // mauve très clair
            Color(0xFFF2FBF8), // vert d’eau très clair
          ],
        ),
        border: Border.all(color: _a(cMauve, .25)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(.04), blurRadius: 18, offset: const Offset(0, 10)),
          BoxShadow(color: Colors.white.withOpacity(.8), blurRadius: 6, offset: const Offset(0, -2)),
        ],
      ),
      child: Row(
        children: [
          tile(icon: Icons.group_rounded, label: 'Total',    value: total,    color: cMauve),
          sep(),
          tile(icon: Icons.check_circle_rounded, label: 'Présents', value: presents, color: const Color(0xFF0B756F)),
          sep(),
          tile(icon: Icons.cancel_rounded,       label: 'Absents', value: absents, color: cRed),
        ],
      ),
    );
  }
}
