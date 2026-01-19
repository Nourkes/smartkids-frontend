import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/inscription.dart';
import '../../services/inscription_api.dart';
import '../../theme/app_colors.dart';
import 'select_classe_sheet.dart';
import '../../utils/niveau_mapper.dart';

/* ==================== THEME ==================== */

class _AppColors {
  static const pink = Color(0xFFFF8383);
  static const yellow = Color(0xFFFFFF74);
  static const mint = Color(0xFFA1D6CB);
  static const lavender = Color(0xFFA19AD3);
  static const stroke = Color(0xFFE1E1E1);
}
String _mapGenre(String? g) {
  if (g == null) return '';
  final v = g.toLowerCase();

  if (v == 'm' || v == 'male' || v == 'masculin' || v == 'garçon') {
    return 'garçon';
  }
  if (v == 'f' || v == 'female' || v == 'feminin' || v == 'fille') {
    return 'fille';
  }
  return '';
}

TextStyle _title20() =>
    GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w600, color: _AppColors.pink);

TextStyle _section16(Color c) =>
    GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600, color: c);

TextStyle _label16() =>
    GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600);

/* ==================== WIDGETS ==================== */

Widget _infoField(String label, String value) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // ✅ TITRE COMME FORMULAIRE
      Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
      ),
      const SizedBox(height: 6),

      // ✅ CHAMP STYLE FORMULAIRE
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: _AppColors.stroke),
          borderRadius: BorderRadius.circular(7),
          color: Colors.grey.shade50,
        ),
        child: Text(
          value.isEmpty ? '—' : value,
          style: GoogleFonts.outfit(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: Colors.black,
          ),
        ),
      ),
    ],
  );
}


/* ==================== PAGE ==================== */

class InscriptionDetailsPage extends StatefulWidget {
  final int inscriptionId;
  const InscriptionDetailsPage({super.key, required this.inscriptionId});

  @override
  State<InscriptionDetailsPage> createState() =>
      _InscriptionDetailsPageState();
}

class _InscriptionDetailsPageState extends State<InscriptionDetailsPage> {
  late Future<Inscription> _future;

  @override
  void initState() {
    super.initState();
    _future = InscriptionApi().getInscription(widget.inscriptionId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(
            Icons.chevron_left_rounded,
            size: 30,
            color: AppColors.pink,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.black),
        title: Text('Détails inscription', style: _title20()),
      ),
      body: FutureBuilder<Inscription>(
        future: _future,
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final ins = snap.data!;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                /* ================= ENFANT ================= */

                _SectionCard(
                  borderColor: _AppColors.yellow,
                  title: 'Informations de l’enfant',
                  titleStyle: _section16(_AppColors.lavender),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _infoField('Prénom', ins.enfantPrenom ?? ''),
                      const SizedBox(height: 12),
                      _infoField('Nom', ins.enfantNom),
                      const SizedBox(height: 12),
                      Text('Sexe', style: _label16()),
                      const SizedBox(height: 6),

                      IgnorePointer(
                        ignoring: true, // 🔒 lecture seule
                        child: Row(
                          children: [
                            Expanded(
                              child: RadioListTile<String>(
                                title: const Text(
                                  'Garçon',
                                  style: TextStyle(color: Colors.black), // ✅ noir
                                ),
                                value: 'garçon',
                                groupValue: _mapGenre(ins.genreEnfant),
                                onChanged: (_) {}, // ⚠️ PAS null
                                activeColor: _AppColors.lavender,
                                dense: true,
                              ),
                            ),
                            Expanded(
                              child: RadioListTile<String>(
                                title: const Text(
                                  'Fille',
                                  style: TextStyle(color: Colors.black), // ✅ noir
                                ),
                                value: 'fille',
                                groupValue: _mapGenre(ins.genreEnfant),
                                onChanged: (_) {}, // ⚠️ PAS null
                                activeColor: _AppColors.lavender,
                                dense: true,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),
                      Text('Date de naissance', style: _label16()),
                      const SizedBox(height: 6),

                      Row(
                        children: [
                          _dateBox(ins.dateNaissanceEnfant, part: 'dd'),
                          const SizedBox(width: 10),
                          _dateBox(ins.dateNaissanceEnfant, part: 'mm'),
                          const SizedBox(width: 10),
                          _dateBox(ins.dateNaissanceEnfant, part: 'yyyy', width: 92),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _infoField(
                        'Niveau scolaire',
                        NiveauMapper.label(ins.niveauSouhaite),
                      ),
                      if (ins.allergies != null && ins.allergies!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _infoField('Allergies', ins.allergies!.join(', ')),
                      ],
                      if (ins.problemesSante != null && ins.problemesSante!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _infoField('Problèmes de santé', ins.problemesSante!.join(', ')),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                /* ================= PARENT ================= */

                _SectionCard(
                  borderColor: _AppColors.mint,
                  title: 'Informations du parent',
                  titleStyle: _section16(_AppColors.lavender),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _infoField(
                        'Nom complet',
                        '${ins.prenomParent ?? ''} ${ins.nomParent ?? ''}'.trim(),
                      ),
                      const SizedBox(height: 12),
                      _infoField('Téléphone', ins.telephoneParent ?? ''),
                      const SizedBox(height: 12),
                      _infoField('Email', ins.emailParent ?? ''),
                      const SizedBox(height: 12),
                      _infoField('Profession', ins.professionParent ?? ''),
                      const SizedBox(height: 12),
                      _infoField('Adresse', ins.adresseParent ?? ''),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                /* ================= CONTACT URGENCE ================= */

                _SectionCard(
                  borderColor: _AppColors.yellow,
                  title: 'Contact d’urgence',
                  titleStyle: _section16(_AppColors.lavender),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _infoField('Nom', ins.contactUrgenceNom ?? ''),
                      const SizedBox(height: 12),
                      _infoField('Téléphone', ins.contactUrgenceTelephone ?? ''),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                /* ================= INSCRIPTION ================= */

                _SectionCard(
                  borderColor: _AppColors.mint,
                  title: 'Informations inscription',
                  titleStyle: _section16(_AppColors.lavender),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _infoField('Statut', ins.statut),
                      const SizedBox(height: 12),
                      _infoField(
                        'Date inscription',
                        ins.dateInscription?.split('T').first ?? '',
                      ),
                      const SizedBox(height: 12),
                      _infoField('Remarques admin', ins.remarquesAdmin ?? ''),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                /* ================= ACTIONS ADMIN ================= */

                if (ins.statut == 'pending') ...[
                  // ===== Bouton ACCEPTER =====
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _AppColors.lavender,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 2,
                    ),
                    onPressed: () async {
                      final classeId = await showSelectClasseSheet(
                        context,
                        ins.niveauSouhaite,
                      );
                      if (classeId != null) {
                        await InscriptionApi().accept(ins.id, classeId);
                        if (mounted) {
                          Navigator.of(context).pop(true); // ✅ REDIRECTION
                        }
                      }
                    },
                    child: const Text(
                      '✔ Accepter & assigner une classe',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ===== Ligne : EN ATTENTE + REFUSER =====
                  Row(
                    children: [
                      // ⏳ Mettre en attente
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: _AppColors.mint),
                            foregroundColor: _AppColors.mint,
                            minimumSize: const Size(double.infinity, 46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.hourglass_empty, size: 18),
                          label: const Text(
                            'Mettre en attente',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          onPressed: () async {
                            await InscriptionApi().wait(ins.id);
                            if (mounted) {
                              Navigator.of(context).pop(true); // ✅ REDIRECTION
                            }                          },
                        ),
                      ),

                      const SizedBox(width: 12),

                      // ❌ Refuser
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.red),
                            foregroundColor: Colors.red,
                            minimumSize: const Size(double.infinity, 46),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.close, size: 18),
                          label: const Text(
                            'Refuser',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          onPressed: () async {
                            await InscriptionApi().reject(ins.id);
                            if (mounted) {
                              Navigator.of(context).pop(true); // ✅ REDIRECTION
                            }                          },
                        ),
                      ),
                    ],
                  ),
                ]

              ],
            ),
          );
        },
      ),
    );
  }

  Widget _dateBox(String? isoDate,
      {required String part, double width = 64}) {
    String value = '';

    if (isoDate != null && isoDate.contains('-')) {
      final d = DateTime.tryParse(isoDate);
      if (d != null) {
        if (part == 'dd') value = d.day.toString().padLeft(2, '0');
        if (part == 'mm') value = d.month.toString().padLeft(2, '0');
        if (part == 'yyyy') value = d.year.toString();
      }
    }

    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: _AppColors.stroke),
          borderRadius: BorderRadius.circular(7),
          color: Colors.grey.shade50,
        ),
        child: Text(value.isEmpty ? '—' : value),
      ),
    );
  }
}

/* ==================== SECTION CARD ==================== */

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.borderColor,
    required this.title,
    required this.titleStyle,
    required this.child,
  });

  final Color borderColor;
  final String title;
  final TextStyle titleStyle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(title, style: titleStyle),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
