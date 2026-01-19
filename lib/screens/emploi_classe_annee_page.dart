// lib/screens/emploi_classe_annee_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/emploi_api.dart';
import '../models/emploi_template.dart';
import '../theme/app_colors.dart';
import '../widgets/admin_top_bar.dart';
import '../widgets/course_card.dart';
import 'generate_emplois_page.dart';

class EmploiClasseAnneePage extends StatefulWidget {
  const EmploiClasseAnneePage({super.key});
  static const route = '/admin/emplois/classe-annee';

  @override
  State<EmploiClasseAnneePage> createState() => _EmploiClasseAnneePageState();
}

class _EmploiClasseAnneePageState extends State<EmploiClasseAnneePage> {
  late final EmploiApi _api;
  final _classeIdCtrl = TextEditingController(text: '2');

  bool _loading = false;
  EmploiTemplate? _template;

  final palette = [
    AppColors.mint,
    AppColors.lavender,
    AppColors.yellow,
    AppColors.pink,
  ];

  @override
  void initState() {
    super.initState();
    _api = EmploiApi(ApiClient());
  }
  InputDecoration _input(String label) => InputDecoration(
    labelText: label,

    // 🏷️ LABEL
    labelStyle: GoogleFonts.poppins(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      color: Colors.black,
    ),

    floatingLabelStyle: GoogleFonts.poppins(
      fontSize: 17,
      fontWeight: FontWeight.w500,
      color: Colors.black,
    ),

    filled: true,
    fillColor: Colors.white,

    contentPadding:
    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),

    // ⬜️ BORDER NORMAL
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: Colors.black.withOpacity(0.15),
        width: 1,
      ),
    ),

    // 🎯 BORDER FOCUS
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(
        color: AppColors.mint,
        width: 1.4,
      ),
    ),
  );

  Map<int, String> get _dayName => const {
    1: 'Lundi',
    2: 'Mardi',
    3: 'Mercredi',
    4: 'Jeudi',
    5: 'Vendredi',
    6: 'Samedi',
  };

  Map<int, List<EmploiSlot>> _groupByDay(List<EmploiSlot> slots) {
    final map = <int, List<EmploiSlot>>{};
    for (final s in slots) {
      map.putIfAbsent(s.jourSemaine, () => []).add(s);
    }
    for (final v in map.values) {
      v.sort((a, b) => a.debut.compareTo(b.debut));
    }
    return map;
  }

  Future<void> _fetch() async {
    FocusScope.of(context).unfocus();

    final id = int.tryParse(_classeIdCtrl.text.trim());
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ID de classe invalide')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      if (!ApiConfig.isLoggedIn) {
        await _api.login('admin1@smartkids.tn', 'Admin#2025!');
      }
      final tpl = await _api.getActiveTemplateForClass(id);
      if (!mounted) return;
      setState(() => _template = tpl);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final slots = _template?.slots ?? const <EmploiSlot>[];
    final grouped = _groupByDay(slots);
    final days = (grouped.keys.toList()..sort());

    return Scaffold(
      backgroundColor: Colors.white,

      /* ================= APP BAR ================= */
      appBar: const AdminTopBar(
        title: 'Gérer Emploi',
      ),

      /* ================= FAB : CRÉER EMPLOI ================= */
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.pink,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(
          Icons.add,
          color: Colors.white,
          size: 28,
        ),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const GenerateEmploisPage(),
            ),
          );
        },
      ),

      /* ================= BODY ================= */
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        children: [
          // ⬇️ TON CONTENU EXISTANT (inchangé)




          TextFormField(
            controller: _classeIdCtrl,
            keyboardType: TextInputType.visiblePassword,
            inputFormatters: [
              TextInputFormatter.withFunction((oldV, newV) {
                final t = newV.text
                    .replaceAll('\u200F','')
                    .replaceAll('\u200E','')
                    .replaceAll(RegExp(r'[،٬٫，；;]'), ',');
                return newV.copyWith(
                  text: t,
                  selection: TextSelection.collapsed(offset: t.length),
                );
              }),
            ],
            decoration: _input('Classe ID'),
          ),


          const SizedBox(height: 14),

          /* --------- Bouton --------- */
          FilledButton(
            onPressed: _loading ? null : _fetch,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.mint,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _loading
                ? const Text('Chargement...')
                : const Text(
              'Charger le template actif',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),

          const SizedBox(height: 16),

          if (_template != null) ...[
            Text(
              'Période : '
                  '${_template!.periodStart.toString().substring(0, 10)} '
                  '→ ${_template!.periodEnd.toString().substring(0, 10)}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Version ${_template!.version} • ${_template!.status}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black54,
              ),
            ),

            const SizedBox(height: 12),
          ],

          if (slots.isEmpty && !_loading)
            const Text(
              'Aucun cours pour cette classe.',
              style: TextStyle(color: Colors.black54),
            ),

          /* ================= JOURS ================= */
          ...days.map((d) {
            final daySlots = grouped[d]!;
            return _DayCardAdmin(
              title: _dayName[d] ?? 'Jour $d',
              slots: daySlots,
              palette: palette,
            );
          }),
        ],
      ),
    );
  }
}

/* ================= DAY CARD ================= */

class _DayCardAdmin extends StatelessWidget {
  final String title;
  final List<EmploiSlot> slots;
  final List<Color> palette;

  const _DayCardAdmin({
    required this.title,
    required this.slots,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 10),

          for (int i = 0; i < slots.length; i++) ...[
            Builder(builder: (_) {
              final s = slots[i];
              final border = palette[i % palette.length];

              final room = (s.salleCode ?? s.salleNom)?.trim();
              final roomLabel = room != null && room.isNotEmpty
                  ? 'Salle $room'
                  : (s.salleId != null ? 'Salle #${s.salleId}' : 'Salle —');

              final teacher = (s.educateurNom?.trim().isNotEmpty == true)
                  ? s.educateurNom!
                  : (s.educateurId != null
                  ? 'Éducateur #${s.educateurId}'
                  : '—');

              final matiere = (s.matiereNom?.trim().isNotEmpty == true)
                  ? s.matiereNom!
                  : (s.matiereId != null
                  ? 'Matière #${s.matiereId}'
                  : '—');

              return CourseCard(
                borderColor: border,
                timeRange: '${s.debut} - ${s.fin}',
                title: matiere,
                teacher: teacher,
                room: roomLabel,
              );
            }),
          ],
        ],
      ),
    );
  }
}
