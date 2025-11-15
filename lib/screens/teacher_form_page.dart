// lib/screens/teacher_form_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../models/educateur.dart';
import '../services/api_service.dart';

class TeacherFormPage extends StatefulWidget {
  const TeacherFormPage({super.key, this.initial});
  static const route = '/admin/teachers/form';

  final Educateur? initial;

  @override
  State<TeacherFormPage> createState() => _TeacherFormPageState();
}

class _TeacherFormPageState extends State<TeacherFormPage> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _diplomeCtrl = TextEditingController();
  final _salaireCtrl = TextEditingController();
  final _dateCtrl = TextEditingController(); // ✅ dédié à l’affichage de la date

  DateTime? _dateEmbauche;
  bool _saving = false;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final e = widget.initial;
    if (e != null) {
      _nameCtrl.text = e.displayName.isNotEmpty
          ? e.displayName
          : [e.prenom, e.nom].where((s) => (s ?? '').isNotEmpty).join(' ');
      _emailCtrl.text = e.user?.email ?? '';
      _diplomeCtrl.text = e.diplome ?? '';
      _salaireCtrl.text = e.salaire?.toString() ?? '';
      _dateEmbauche = e.dateEmbauche;
      _dateCtrl.text = _fmt(_dateEmbauche);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _diplomeCtrl.dispose();
    _salaireCtrl.dispose();
    _dateCtrl.dispose();
    super.dispose();
  }

  String _fmt(DateTime? d) => d == null ? '' : DateFormat('yyyy-MM-dd').format(d);

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final init = _dateEmbauche ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: init.isAfter(now) ? now : init,
      firstDate: DateTime(1980),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() {
        _dateEmbauche = picked;
        _dateCtrl.text = _fmt(_dateEmbauche); // ✅ met à jour le champ
      });
    }
  }

  Future<void> _submit() async {
    if (_saving) return;                           // ✅ anti double-tap
    if (!_formKey.currentState!.validate()) return;

    final body = <String, dynamic>{
      'name': _nameCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'diplome': _diplomeCtrl.text.trim().isEmpty ? null : _diplomeCtrl.text.trim(),
      'date_embauche': _dateEmbauche == null ? null : _fmt(_dateEmbauche),
      'salaire': _salaireCtrl.text.trim().isEmpty
          ? null
          : double.tryParse(_salaireCtrl.text.trim().replaceAll(',', '.')),
    };

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await ApiService.updateEducateur(widget.initial!.id, body);
      } else {
        await ApiService.createEducateur(body);
      }

      if (!mounted) return;

      // (optionnel) petit feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEdit ? 'Éducateur mis à jour' : 'Éducateur créé')),
      );

      // ✅ évite _debugLocked: pop au frame suivant
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop(true);
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final violet = const Color(0xFFA19AD3);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Modifier éducateur' : 'Nouvel éducateur'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: 'Supprimer',
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _saving
                  ? null
                  : () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Confirmer'),
                    content: const Text('Supprimer cet éducateur ?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Annuler'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Supprimer'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  try {
                    await ApiService.deleteEducateur(widget.initial!.id);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Éducateur supprimé')),
                    );
                    // ✅ pop au frame suivant
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) Navigator.of(context).pop(true);
                    });
                  } on ApiException catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(e.toString())));
                  }
                }
              },
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                if (_isEdit)
                  _Field(
                    label: 'ID',
                    child: TextFormField(
                      initialValue: widget.initial!.id.toString(),
                      readOnly: true,
                      decoration: _decoration(),
                    ),
                  ),
                _Field(
                  label: 'Name',
                  child: TextFormField(
                    controller: _nameCtrl,
                    decoration: _decoration(hint: 'Nom complet'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Nom requis' : null,
                  ),
                ),
                _Field(
                  label: 'Email',
                  child: TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _decoration(hint: 'email@exemple.com'),
                    validator: (v) {
                      final s = v?.trim() ?? '';
                      if (s.isEmpty) return 'Email requis';
                      final ok = RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(s);
                      return ok ? null : 'Email invalide';
                    },
                  ),
                ),
                _Field(
                  label: 'Diplôme',
                  child: TextFormField(
                    controller: _diplomeCtrl,
                    decoration: _decoration(hint: 'ex: Licence ...'),
                  ),
                ),
                _Field(
                  label: 'Date d\'embauche',
                  child: InkWell(
                    onTap: _pickDate,
                    child: IgnorePointer(
                      child: TextFormField(
                        controller: _dateCtrl, // ✅ plus propre
                        decoration: _decoration(hint: 'YYYY-MM-DD')
                            .copyWith(suffixIcon: const Icon(Icons.calendar_today)),
                        validator: (_) => _dateEmbauche == null ? 'Choisir une date' : null,
                      ),
                    ),
                  ),
                ),
                _Field(
                  label: 'Salaire (DT)',
                  child: TextFormField(
                    controller: _salaireCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: _decoration(hint: 'ex: 1200'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      return double.tryParse(v.replaceAll(',', '.')) == null
                          ? 'Nombre invalide'
                          : null;
                    },
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: _saving ? null : _submit,
                    style: FilledButton.styleFrom(backgroundColor: violet),
                    child: _saving
                        ? const SizedBox(
                        width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(
                      _isEdit ? 'Enregistrer' : 'Créer',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration({String? hint}) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
  );
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.poppins(fontSize: 13, color: Colors.black54)),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}
