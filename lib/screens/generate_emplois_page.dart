import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/emploi_api.dart';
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

  /// Parse tolérant : "1,2,4" | "1 2 4" | "1;2;4" | "1،2٬4" | "1，2"
  List<int> _parseIds(String raw) {
    final noMarks = raw.replaceAll('\u200F', '').replaceAll('\u200E', '');
    final normalized = noMarks.replaceAll(RegExp(r'[،٬٫，；;]'), ',');
    final parts = normalized.split(RegExp(r'[^0-9]+'));
    final ids = <int>[];
    for (final p in parts) {
      if (p.isEmpty) continue;
      final v = int.tryParse(p);
      if (v != null) ids.add(v);
    }
    return ids;
  }

  Future<void> _generateAll() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await _ensureLogged();

      final ids = _parseIds(_classeIdsCtrl.text);
      final res = await _api.generateAll(
        classeIds: ids.isEmpty ? null : ids, // null => TOUTES les classes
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
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Template publié ✅')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Publish: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openPreview(int templateId) async {
    await _ensureLogged();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TemplateCalendarPage(templateId: templateId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Générer emplois')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _classeIdsCtrl,
              keyboardType: TextInputType.visiblePassword, // clavier avec virgule
              enableSuggestions: false,
              autocorrect: false,
              inputFormatters: [
                TextInputFormatter.withFunction((oldValue, newValue) {
                  var t = newValue.text
                      .replaceAll('\u200F', '')
                      .replaceAll('\u200E', '')
                      .replaceAll(RegExp(r'[、，؛،٬٫；;]'), ',');
                  return newValue.copyWith(
                    text: t,
                    selection: TextSelection.collapsed(offset: t.length),
                  );
                }),
              ],
              decoration: const InputDecoration(
                labelText: 'IDs des classes (ex: 1,2,4) — laisser vide pour TOUTES',
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _periodStartCtrl,
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: 'Début période',
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.date_range),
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
                    decoration: InputDecoration(
                      labelText: 'Fin période',
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.date_range),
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
              decoration: InputDecoration(
                labelText: 'Effectif à partir de',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.date_range),
                  onPressed: () => _pickDate(_effectiveCtrl),
                ),
              ),
              validator: (v) => v!.isEmpty ? 'Obligatoire' : null,
            ),
            const SizedBox(height: 12),

            SwitchListTile(
              value: _publishAuto,
              onChanged: (v) => setState(() => _publishAuto = v),
              title: const Text('Publier automatiquement après génération'),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 16),

            FilledButton.icon(
              onPressed: _loading ? null : _generateAll,
              icon: const Icon(Icons.auto_awesome),
              label: _loading
                  ? const Text('Génération...')
                  : const Text('Générer les emplois'),
            ),
            const SizedBox(height: 24),

            if (_result.isNotEmpty)
              const Text(
                'Résultat',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),

            ..._result.map(
                  (row) => Card(
                child: ListTile(
                  title: Text(
                    'Classe #${row['classe_id']}  •  template: ${row['template_id']}',
                  ),
                  subtitle: Text(
                    'slots: ${row['slots']}  •  non placés: ${row['unplaced']}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Aperçu calendrier',
                        icon: const Icon(Icons.visibility),
                        onPressed: _loading
                            ? null
                            : () => _openPreview(row['template_id'] as int),
                      ),
                      IconButton(
                        tooltip: 'Publier',
                        icon: const Icon(Icons.publish),
                        onPressed:
                        _loading ? null : () => _publish(row['template_id'] as int),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
