// lib/pages/formulaire_inscription_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';


import '../services/api_service.dart';
import '../models/classe.dart';
import '../models/enfant.dart';
import '../models/parent_model.dart';
import '../models/user.dart';
import '../models/create_enfant_request.dart';


/* ==================== THEME (couleurs & styles) ==================== */


class _AppColors {
  static const pink = Color(0xFFFF8383);   // titre
  static const yellow = Color(0xFFFFFF74); // cadre enfant
  static const mint = Color(0xFFA1D6CB);   // cadre parent
  static const lavender = Color(0xFFA19AD3);
  static const stroke = Color(0xFFE1E1E1); // champs
}


TextStyle _title20() =>
    GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w600, color: _AppColors.pink);


TextStyle _section16(Color c) =>
    GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600, color: c);


TextStyle _label16() =>
    GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black);


InputDecoration _fieldDeco(String label, {Widget? suffixIcon}) => InputDecoration(
  labelText: label,
  labelStyle: _label16(),
  suffixIcon: suffixIcon,
  isDense: true,
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(7),
    borderSide: const BorderSide(color: _AppColors.stroke, width: 1),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(7),
    borderSide: const BorderSide(color: _AppColors.stroke, width: 1),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(7),
    borderSide: const BorderSide(color: _AppColors.stroke, width: 1),
  ),
  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
);


/* ==================== PAGE ==================== */


class FormulaireInscriptionPage extends StatefulWidget {
  const FormulaireInscriptionPage({
    super.key,
    this.enfant,
    this.readOnly = false, // 👈 AJOUT ICI
  });


  final Enfant? enfant;
  final bool readOnly;


  static const route = '/formulaire-inscription';


  @override
  State<FormulaireInscriptionPage> createState() =>
      _FormulaireInscriptionPageState();
}




class _FormulaireInscriptionPageState extends State<FormulaireInscriptionPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;


  bool get _isEdit => widget.enfant != null;


  // Enfant
  final _enfantPrenomController = TextEditingController();
  final _enfantNomController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _remarquesMedicalesController = TextEditingController();
  final _ddCtrl = TextEditingController();
  final _mmCtrl = TextEditingController();
  final _yyyyCtrl = TextEditingController();


  // Parent (création)
  final _parentPrenomController = TextEditingController();
  final _parentNomController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _professionController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _adresseController = TextEditingController();
  final _contactUrgenceNomController = TextEditingController();
  final _contactUrgenceTelController = TextEditingController();
  final _parentIdController = TextEditingController(); // création avec parent existant (1 seul id)


  // Parent (édition) — on ne modifie que les IDs
  final _parentIdsCtrl = TextEditingController(); // ex: "12,16"


  String? _sexeSelectionne;     // 'garçon' | 'fille'
  int? _classeId;               // id de classe (int)
  bool _parentExiste = false;   // utilisé seulement en création


  List<Classe> _classes = [];


  @override
  void initState() {
    super.initState();
    _loadClasses();
    _prefillIfEdit();
  }


  Future<void> _loadClasses() async {
    try {
      final list = await ApiService.getClasses();
      if (mounted) setState(() => _classes = list);
    } catch (e) {
      _showErrorDialog('Erreur chargement classes: $e');
    }
  }


  void _prefillIfEdit() {
    if (!_isEdit) return;
    final e = widget.enfant!;
    _enfantPrenomController.text = e.prenom ?? '';
    _enfantNomController.text = e.nom ?? '';
    _sexeSelectionne = e.sexe ?? 'fille';
    if (e.dateNaissance != null) {
      _ddCtrl.text = e.dateNaissance!.day.toString().padLeft(2, '0');
      _mmCtrl.text = e.dateNaissance!.month.toString().padLeft(2, '0');
      _yyyyCtrl.text = e.dateNaissance!.year.toString();
    }
    _classeId = e.classeId;
    _allergiesController.text = e.allergies ?? '';
    _remarquesMedicalesController.text = e.remarquesMedicales ?? '';
    // Pré-remplir les IDs parents
    _parentIdsCtrl.text = (e.parentIds ?? <int>[]).join(',');
    // En mode édition on n'affiche pas la création de parent
    _parentExiste = true;
  }


  DateTime? _composeDate() {
    final dd = int.tryParse(_ddCtrl.text);
    final mm = int.tryParse(_mmCtrl.text);
    final yy = int.tryParse(_yyyyCtrl.text);
    if (dd == null || mm == null || yy == null) return null;
    if (mm < 1 || mm > 12 || dd < 1 || dd > 31 || yy < 1900) return null;
    try {
      return DateTime(yy, mm, dd);
    } catch (_) {
      return null;
    }
  }


  List<int> _parseParentIds(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return [];
    return t
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .map(int.parse)
        .toList();
  }


  Future<void> _soumettreFomulaire() async {
    if (!_formKey.currentState!.validate()) return;


    final d = _composeDate();
    if (d == null) return _showErrorDialog('Date de naissance invalide.');
    if (_sexeSelectionne == null) return _showErrorDialog('Sélectionne le sexe.');
    if (_classeId == null) return _showErrorDialog('Sélectionne le niveau scolaire.');


    setState(() => _isLoading = true);
    try {
      if (_isEdit) {
        // ================== PUT (édition) ==================
        final body = <String, dynamic>{
          'prenom': _enfantPrenomController.text.trim(),
          'nom': _enfantNomController.text.trim(),
          'sexe': _sexeSelectionne,
          'date_naissance':
          '${_yyyyCtrl.text}-${_mmCtrl.text.padLeft(2, '0')}-${_ddCtrl.text.padLeft(2, '0')}',
          'classe_id': _classeId,
          'allergies': _allergiesController.text.trim().isEmpty
              ? null
              : _allergiesController.text.trim(),
          'remarques_medicales': _remarquesMedicalesController.text.trim().isEmpty
              ? null
              : _remarquesMedicalesController.text.trim(),
        };


        // On n’envoie parent_ids que si l’utilisateur a renseigné le champ
        if (_parentIdsCtrl.text.trim().isNotEmpty) {
          body['parent_ids'] = _parseParentIds(_parentIdsCtrl.text);
        }


        // ⚠️ Nécessite ApiService.updateEnfantFields (PUT Map<String,dynamic>)
        final updated =
        await ApiService.updateEnfantFields(widget.enfant!.id!, body);


        _showSuccessDialog('Élève mis à jour.');
        if (mounted) Navigator.pop(context, updated);
      } else {
        // ================== POST (création) ==================
        final enfant = Enfant(
          prenom: _enfantPrenomController.text.trim(),
          nom: _enfantNomController.text.trim(),
          sexe: _sexeSelectionne!,
          dateNaissance: d,
          classeId: _classeId,
          allergies: _allergiesController.text.trim().isEmpty
              ? null
              : _allergiesController.text.trim(),
          remarquesMedicales: _remarquesMedicalesController.text.trim().isEmpty
              ? null
              : _remarquesMedicalesController.text.trim(),
        );


        if (_parentExiste) {
          if (_parentIdController.text.trim().isEmpty) {
            return _showErrorDialog('Entre l’ID du parent.');
          }
          final req = CreateEnfantRequest.existingParent(
            enfant: enfant,
            parentsExistants: [int.parse(_parentIdController.text.trim())],
          );
          await ApiService.createEnfantWithExistingParent(req);
          _showSuccessDialog('Enfant inscrit avec le parent existant.');
        } else {
          final user = User(
            name:
            '${_parentPrenomController.text.trim()} ${_parentNomController.text.trim()}',
            email: _emailController.text.trim(),
            role: 'parent',
          );


          final parent = ParentModel(
            userId: 0, // sera créé côté back
            telephone: _telephoneController.text.trim(),
            adresse: _adresseController.text.trim().isEmpty
                ? null
                : _adresseController.text.trim(),
            profession: _professionController.text.trim().isEmpty
                ? null
                : _professionController.text.trim(),
            contactUrgenceNom:
            _contactUrgenceNomController.text.trim().isNotEmpty
                ? _contactUrgenceNomController.text.trim()
                : null,
            contactUrgenceTelephone:
            _contactUrgenceTelController.text.trim().isNotEmpty
                ? _contactUrgenceTelController.text.trim()
                : null,
          );


          final req = CreateEnfantRequest.newParent(
            enfant: enfant,
            nouveauParent: parent,
            nouveauUser: user,
            motDePasse: _passwordController.text,
          );


          final (e, p, message) =
          await ApiService.createEnfantWithNewParent(req);
          _showSuccessDialog(
              message.isNotEmpty ? message : 'Enfant et parent créés avec succès.');
        }


        _resetForm();
      }
    } on ApiException catch (e) {
      _showErrorDialog(e.toString());
    } catch (e) {
      _showErrorDialog('Erreur: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }


  void _resetForm() {
    _formKey.currentState?.reset();
    for (final c in [
      _enfantPrenomController,
      _enfantNomController,
      _allergiesController,
      _remarquesMedicalesController,
      _ddCtrl,
      _mmCtrl,
      _yyyyCtrl,
      _parentPrenomController,
      _parentNomController,
      _telephoneController,
      _professionController,
      _emailController,
      _passwordController,
      _adresseController,
      _contactUrgenceNomController,
      _contactUrgenceTelController,
      _parentIdController,
      _parentIdsCtrl,
    ]) {
      c.clear();
    }
    setState(() {
      _sexeSelectionne = null;
      _classeId = null;
      _parentExiste = false;
    });
  }


  void _showSuccessDialog(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Succès'),
        content: Text(msg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))
        ],
      ),
    );
  }


  void _showErrorDialog(String msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Erreur'),
        content: Text(msg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(_isEdit ? 'Modifier l’élève' : 'Formulaire d’inscription',
            style: _title20()),
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              // ========= Carte ENFANT =========
              _SectionCard(
                borderColor: _AppColors.yellow,
                title: 'Informations de l’enfant',
                titleStyle: _section16(_AppColors.lavender),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Prénom / Nom
                    Row(
                      children: [
                        Expanded(
                            child: _tf(_enfantPrenomController, 'Prénom',
                                required: true)),
                        const SizedBox(width: 14),
                        Expanded(
                            child:
                            _tf(_enfantNomController, 'Nom', required: true)),
                      ],
                    ),
                    const SizedBox(height: 12),


                    // Sexe
                    Text('Sexe', style: _label16()),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Garçon'),
                            value: 'garçon',
                            groupValue: _sexeSelectionne,
                            onChanged: (v) => setState(() => _sexeSelectionne = v),
                            activeColor: _AppColors.lavender,
                            dense: true,
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Fille'),
                            value: 'fille',
                            groupValue: _sexeSelectionne,
                            onChanged: (v) => setState(() => _sexeSelectionne = v),
                            activeColor: _AppColors.lavender,
                            dense: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),


                    // Date de naissance (DD MM YYYY)
                    Text('Date de naissance', style: _label16()),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _miniDateField(_ddCtrl, hint: 'DD', max: 2),
                        const SizedBox(width: 10),
                        _miniDateField(_mmCtrl, hint: 'MM', max: 2),
                        const SizedBox(width: 10),
                        _miniDateField(_yyyyCtrl, hint: 'YYYY', max: 4, width: 92),
                      ],
                    ),
                    const SizedBox(height: 12),


                    // Allergie / Remarque
                    Row(
                      children: [
                        Expanded(
                            child:
                            _tf(_allergiesController, 'Allergie', maxLines: 2)),
                        const SizedBox(width: 14),
                        Expanded(
                            child: _tf(_remarquesMedicalesController,
                                'Remarque médicale',
                                maxLines: 2)),
                      ],
                    ),
                    const SizedBox(height: 12),


                    // Niveau scolaire
                    DropdownButtonFormField<int>(
                      value: _classeId,
                      items: _classes
                          .map((c) => DropdownMenuItem<int>(
                        value: c.id,
                        child: Text(c.niveau, style: _label16()),
                      ))
                          .toList(),
                      onChanged: (v) => setState(() => _classeId = v),
                      decoration: _fieldDeco('Niveau scolaire'),
                      validator: (v) => v == null ? 'Requis' : null,
                    ),
                  ],
                ),
              ),


              const SizedBox(height: 16),


              // ========= Carte PARENT =========
              _SectionCard(
                borderColor: _AppColors.mint,
                title: 'Informations de parent',
                titleStyle: _section16(_AppColors.lavender),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_isEdit) ...[
                      // ---------- MODE ÉDITION : uniquement les IDs ----------
                      _tf(
                        _parentIdsCtrl,
                        'IDs des parents (séparés par des virgules)',
                        keyboardType: TextInputType.text,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Ex.: 12,16 — laisse vide pour ne pas modifier les liens parents.',
                        style: GoogleFonts.outfit(
                            fontSize: 12, color: Colors.black54),
                      ),
                    ] else ...[
                      // ---------- MODE CRÉATION : ton UI initial ----------
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Text('Si parent existe', style: _label16()),
                                const SizedBox(width: 10),
                                Switch(
                                  value: _parentExiste,
                                  onChanged: (v) =>
                                      setState(() => _parentExiste = v),
                                  activeColor: _AppColors.lavender,
                                ),
                              ],
                            ),
                          ),
                          if (_parentExiste)
                            SizedBox(
                              width: 140,
                              child: _tf(_parentIdController, 'Parent ID',
                                  keyboardType: TextInputType.number,
                                  required: true),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),


                      if (!_parentExiste) ...[
                        Row(
                          children: [
                            Expanded(
                                child: _tf(_parentPrenomController, 'Prénom',
                                    required: true)),
                            const SizedBox(width: 14),
                            Expanded(
                                child:
                                _tf(_parentNomController, 'Nom', required: true)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                                child: _tf(_telephoneController, 'Téléphone',
                                    keyboardType: TextInputType.phone,
                                    required: true)),
                            const SizedBox(width: 14),
                            Expanded(
                                child:
                                _tf(_professionController, 'Profession')),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _tf(_emailController, 'Email',
                            keyboardType: TextInputType.emailAddress,
                            required: true,
                            email: true),
                        const SizedBox(height: 12),
                        _tf(_passwordController, 'Mot de passe',
                            obscure: true, required: true, minLen8: true),
                        const SizedBox(height: 12),
                        _tf(_adresseController, 'Adresse', maxLines: 2),
                        const SizedBox(height: 12),
                        Text("Contact d'urgence", style: _label16()),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                                child:
                                _tf(_contactUrgenceNomController, 'Nom')),
                            const SizedBox(width: 14),
                            Expanded(
                                child: _tf(_contactUrgenceTelController,
                                    'Téléphone',
                                    keyboardType: TextInputType.phone)),
                          ],
                        ),
                      ],
                    ],
                  ],
                ),
              ),


              const SizedBox(height: 24),


              // Bouton Envoyer / Enregistrer
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _soumettreFomulaire,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _AppColors.lavender,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                      : Text(
                    _isEdit ? 'Enregistrer' : 'Envoyer',
                    style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }


  // ====== Widgets courts ======


  Widget _tf(
      TextEditingController c,
      String label, {
        bool required = false,
        bool email = false,
        bool obscure = false,
        bool minLen8 = false,
        TextInputType? keyboardType,
        int maxLines = 1,
      }) {
    return TextFormField(
      controller: c,
      enabled: !widget.readOnly,
      obscureText: obscure,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: (v) {
        final t = (v ?? '').trim();
        if (required && t.isEmpty) return 'Requis';
        if (email &&
            t.isNotEmpty &&
            !RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(t)) {
          return 'Email invalide';
        }
        if (minLen8 && t.length < 8) return 'Minimum 8 caractères';
        return null;
      },
      decoration: _fieldDeco(label),
      style: _label16(),
    );
  }


  Widget _miniDateField(TextEditingController c,
      {required String hint, required int max, double width = 64}) {
    return SizedBox(
      width: width,
      child: TextFormField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(max)
        ],
        decoration: _fieldDeco(hint),
        style: _label16(),
        validator: (v) => (v == null || v.trim().isEmpty) ? 'Requis' : null,
      ),
    );
  }


  @override
  void dispose() {
    for (final c in [
      _enfantPrenomController,
      _enfantNomController,
      _allergiesController,
      _remarquesMedicalesController,
      _ddCtrl,
      _mmCtrl,
      _yyyyCtrl,
      _parentPrenomController,
      _parentNomController,
      _telephoneController,
      _professionController,
      _emailController,
      _passwordController,
      _adresseController,
      _contactUrgenceNomController,
      _contactUrgenceTelController,
      _parentIdController,
      _parentIdsCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }
}


/* ==================== Section Card ==================== */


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
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(.05),
              blurRadius: 10,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          Text(title, style: titleStyle),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
