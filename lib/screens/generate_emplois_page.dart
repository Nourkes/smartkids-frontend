import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/emploi_api.dart';
import '../theme/app_colors.dart';
import 'template_calendar_page.dart';

class GenerateEmploisPage extends StatefulWidget {
  const GenerateEmploisPage({super.key});
  static const route = '/admin/emploi-templates/generate';

  @override
  State<GenerateEmploisPage> createState() => _GenerateEmploisPageState();
}

class _GenerateEmploisPageState extends State<GenerateEmploisPage> {
  late final EmploiApi _api;
  final _formKey = GlobalKey<FormState>();

  final _classeIdsCtrl = TextEditingController(text: '1,2,4');
  final _periodStartCtrl = TextEditingController(text: '2025-09-01');
  final _periodEndCtrl = TextEditingController(text: '2026-06-30');
  final _effectiveCtrl = TextEditingController(text: '2025-09-01');

  bool _loading = false;
  bool _publishAuto = false;
  List<Map<String, dynamic>> _result = [];

  @override
  void initState() {
    super.initState();
    _api = EmploiApi(ApiClient());
  }

  @override
  void dispose() {
    _classeIdsCtrl.dispose();
    _periodStartCtrl.dispose();
    _periodEndCtrl.dispose();
    _effectiveCtrl.dispose();
    super.dispose();
  }

  /* ========================= HELPERS ========================= */

  InputDecoration _input(String label) => InputDecoration(
    labelText: label,

    // 🏷️ LABEL (titre)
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
        color: Colors.black.withOpacity(0.15), // 🖤 noir clair
        width: 1,
      ),
    ),

    // 🎯 BORDER FOCUS
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(
        color: AppColors.mint, // mint au focus
        width: 1.4,
      ),
    ),
  );

  Future<void> _pickDate(TextEditingController c) async {
    final now = DateTime.now();
    DateTime init = now;
    try {
      final p = c.text.split('-').map(int.parse).toList();
      if (p.length == 3) init = DateTime(p[0], p[1], p[2]);
    } catch (_) {}
    final d = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (d != null) {
      c.text =
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _ensureLogged() async {
    if (!ApiConfig.isLoggedIn) {
      await _api.login('admin1@smartkids.tn', 'Admin#2025!');
    }
  }

  List<int> _parseIds(String raw) {
    final normalized =
    raw.replaceAll(RegExp(r'[،٬٫，；;]'), ',').split(RegExp(r'[^0-9]+'));
    return normalized
        .where((e) => e.isNotEmpty)
        .map(int.tryParse)
        .whereType<int>()
        .toList();
  }

  /* ========================= ACTIONS ========================= */

  Future<void> _generateAll() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await _ensureLogged();

      final ids = _parseIds(_classeIdsCtrl.text);
      final res = await _api.generateAll(
        classeIds: ids.isEmpty ? null : ids,
        periodStart: _periodStartCtrl.text,
        periodEnd: _periodEndCtrl.text,
        effectiveFrom: _effectiveCtrl.text,
        publish: _publishAuto,
      );

      setState(() => _result = res);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _publish(int templateId) async {
    setState(() => _loading = true);
    try {
      await _api.publish(templateId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Template publié')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openPreview(int templateId) async {
    await _ensureLogged();
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TemplateCalendarPage(templateId: templateId),
      ),
    );
  }

  /* ========================= UI ========================= */

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              /// HEADER
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      size: 30,
                      color: AppColors.pink,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Générer emplois',
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: AppColors.pink,
                      fontSize: 22,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              TextFormField(
                controller: _classeIdsCtrl,
                decoration: _input(
                    'IDs des classes (ex: 1,2,4) — laisser vide pour TOUTES'),
                keyboardType: TextInputType.visiblePassword,
                inputFormatters: [
                  TextInputFormatter.withFunction((o, n) {
                    final t =
                    n.text.replaceAll(RegExp(r'[،٬٫，；;]'), ',');
                    return n.copyWith(
                        text: t,
                        selection:
                        TextSelection.collapsed(offset: t.length));
                  })
                ],
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _periodStartCtrl,
                      readOnly: true,
                      decoration: _input('Début période').copyWith(
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.date_range,
                              color: AppColors.lavender),
                          onPressed: () => _pickDate(_periodStartCtrl),
                        ),
                      ),
                      validator: (v) => v!.isEmpty ? 'Obligatoire' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _periodEndCtrl,
                      readOnly: true,
                      decoration: _input('Fin période').copyWith(
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.date_range,
                              color: AppColors.lavender),
                          onPressed: () => _pickDate(_periodEndCtrl),
                        ),
                      ),
                      validator: (v) => v!.isEmpty ? 'Obligatoire' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _effectiveCtrl,
                readOnly: true,
                decoration: _input('Effectif à partir de').copyWith(
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.date_range,
                        color: AppColors.lavender),
                    onPressed: () => _pickDate(_effectiveCtrl),
                  ),
                ),
                validator: (v) => v!.isEmpty ? 'Obligatoire' : null,
              ),
              const SizedBox(height: 12),

              SwitchListTile(
                value: _publishAuto,
                onChanged: (v) => setState(() => _publishAuto = v),
                activeColor: AppColors.mint,
                title: Text(
                  'Publier automatiquement après génération',
                  style:
                  GoogleFonts.poppins(fontWeight: FontWeight.w500),
                ),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 16),

              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _loading ? null : _generateAll,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.mint,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // ⬅️ Icône à gauche
                      Positioned(
                        left: 12,
                        child: Icon(
                          Icons.auto_awesome,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),

                      // 🏷️ Texte parfaitement centré
                      Text(
                        _loading ? 'Génération...' : 'Générer les emplois',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              if (_result.isNotEmpty)
                Text(
                  'Résultat',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),

              ..._result.map(
                    (row) => Container(
                  margin: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    color: Colors.white, // ⬅ fond blanc
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.mint, // ⬅ stroke mint
                      width: 1.3,
                    ),
                  ),
                  child: ListTile(
                    contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),

                    title: Text(
                      'Classe #${row['classe_id']} • Template ${row['template_id']}',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w500,
                        fontSize: 15,
                        color: Colors.black,
                      ),
                    ),

                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Slots: ${row['slots']} • Non placés: ${row['unplaced']}',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),

                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.visibility,
                            color: AppColors.lavender,
                          ),
                          onPressed: _loading
                              ? null
                              : () => _openPreview(row['template_id'] as int),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.publish,
                            color: AppColors.mint,
                          ),
                          onPressed: _loading
                              ? null
                              : () => _publish(row['template_id'] as int),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            ],
          ),
        ),
      ),
    );
  }
}
