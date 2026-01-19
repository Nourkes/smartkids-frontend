// lib/screens/educateur/presence_mark_page.dart
import 'package:flutter/material.dart';

import '../../models/classe.dart';
import '../../models/enfant.dart';
import '../../services/presence_api.dart';
import '../../widgets/edu_top_bar.dart';
import '../../widgets/edu_side_drawer.dart';
import '../../theme/app_colors.dart';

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

  Color _a(Color c, double a) {
    try {
      return c.withValues(alpha: a);
    } catch (_) {
      return c.withOpacity(a);
    }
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
        ..addEntries(
          list.where((e) => e.id != null).map(
                (e) => MapEntry(e.id!, false),
          ),
        );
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
        'statut': (_absent[e.id!] ?? false) ? 'absent' : 'present',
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


  void _toast(String m) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    final total = _eleves.length;
    final absents = _absent.values.where((v) => v == true).length;
    final presents = total - absents;

    return Scaffold(
      appBar: const EduTopBar(title: 'Présences'),
      drawer: const EduSideDrawer(),
      backgroundColor: AppColors.pageBg,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: _ClassSelector(
              label: 'Classe',
              valueText: _selected == null
                  ? 'Sélectionner'
                  : (_selected!.nom ??
                  'Classe ${_selected!.id} (${_selected!.niveau})'),
              accent: AppColors.lavender,
              onTap: () async {
                final picked =
                await showModalBottomSheet<Classe>(
                  context: context,
                  backgroundColor: Colors.white,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(22),
                    ),
                  ),
                  builder: (_) => _ClassPickerSheet(
                    classes: _classes,
                    selected: _selected,
                    mauve: AppColors.lavender,
                    green: AppColors.mint,
                  ),
                );
                if (picked != null && picked != _selected) {
                  setState(() => _selected = picked);
                  await _loadEleves();
                }
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: _PresenceStatsCard(
              total: total,
              presents: presents,
              absents: absents,
            ),
          ),

          Expanded(
            child: ListView.separated(
              padding:
              const EdgeInsets.fromLTRB(16, 8, 16, 12),
              itemCount: _eleves.length,
              separatorBuilder: (_, __) =>
              const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final e = _eleves[i];
                final id = e.id ?? -i;
                final isAbsent = _absent[id] ?? false;

                return InkWell(
                  onTap: () =>
                      setState(() => _absent[id] = !isAbsent),
                  borderRadius: BorderRadius.circular(18),
                  child: AnimatedContainer(
                    duration:
                    const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                      BorderRadius.circular(18),
                      border: Border.all(
                        color: isAbsent
                            ? AppColors.pink
                            .withOpacity(.55)
                            : AppColors.mint
                            .withOpacity(.55),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.shadow,
                          blurRadius: 16,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: isAbsent
                              ? AppColors.pink
                              .withOpacity(.18)
                              : AppColors.mint
                              .withOpacity(.25),
                          child: Icon(
                            Icons.person,
                            color: isAbsent
                                ? AppColors.pink
                                : const Color(0xFF0B756F),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${e.prenom} ${e.nom}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight:
                                  FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding:
                                const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4),
                                decoration: BoxDecoration(
                                  color: isAbsent
                                      ? AppColors.pink
                                      .withOpacity(.12)
                                      : AppColors.mint
                                      .withOpacity(.30),
                                  borderRadius:
                                  BorderRadius.circular(
                                      999),
                                ),
                                child: Text(
                                  isAbsent
                                      ? 'Absent'
                                      : 'Présent',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight:
                                    FontWeight.w800,
                                    color: isAbsent
                                        ? AppColors.pink
                                        : const Color(
                                        0xFF0B756F),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Checkbox(
                          value: isAbsent,
                          onChanged: (v) => setState(
                                  () => _absent[id] = v ?? false),
                          shape: const CircleBorder(),
                          side: BorderSide(
                              color: AppColors.lavender
                                  .withOpacity(.55)),
                          activeColor: AppColors.pink,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          SafeArea(
            minimum:
            const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor:
                  AppColors.lavender,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                    BorderRadius.circular(14),
                  ),
                  shadowColor:
                  AppColors.lavender.withOpacity(.35),
                  elevation: 3,
                ),
                onPressed: _sending ? null : _publier,
                child: _sending
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Text(
                  'Publier la présence',
                  style: TextStyle(
                      fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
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
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 14,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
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
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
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
            const Icon(Icons.keyboard_arrow_down_rounded),
          ],
        ),
      ),
    );
  }
}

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

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => q = v),
            decoration: const InputDecoration(
              hintText: 'Rechercher (nom, niveau…)',
              prefixIcon: Icon(Icons.search),
              filled: true,
              fillColor: AppColors.fieldFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final c = list[i];
                final isSel = widget.selected?.id == c.id;
                return ListTile(
                  onTap: () => Navigator.pop(context, c),
                  leading: CircleAvatar(
                    backgroundColor: isSel
                        ? widget.green.withOpacity(.35)
                        : widget.mauve.withOpacity(.25),
                    child: const Icon(Icons.class_),
                  ),
                  title: Text(c.nom ?? 'Classe ${c.id}'),
                  trailing: isSel
                      ? const Icon(Icons.check_circle,
                      color: AppColors.mint)
                      : null,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PresenceStatsCard extends StatelessWidget {
  const _PresenceStatsCard({
    required this.total,
    required this.presents,
    required this.absents,
  });

  final int total;
  final int presents;
  final int absents;

  @override
  Widget build(BuildContext context) {
    Widget tile(String label, int value, Color color, IconData icon) {
      return Expanded(
        child: Column(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(.15),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 6),
            Text('$value',
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: color)),
            Text(label,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textMuted)),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.lavender.withOpacity(.25)),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          tile('Total', total, AppColors.lavender, Icons.group),
          tile('Présents', presents, AppColors.mint, Icons.check),
          tile('Absents', absents, AppColors.pink, Icons.close),
        ],
      ),
    );
  }
}
