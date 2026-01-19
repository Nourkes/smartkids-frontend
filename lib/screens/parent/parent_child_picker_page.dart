import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;

import '../../services/auth_service.dart';
import '../../state/selected_child_store.dart';
import 'parent_schedule_page.dart';

const String baseUrl = 'http://10.0.2.2:8000';

class ParentChildPickerPage extends StatefulWidget {
  const ParentChildPickerPage({super.key});
  static const route = '/parent/child-picker';

  @override
  State<ParentChildPickerPage> createState() => _ParentChildPickerPageState();
}

class _ParentChildPickerPageState extends State<ParentChildPickerPage> {
  bool _loading = true;
  String? _error;

  List<SelectedChild> _kids = [];

  @override
  void initState() {
    super.initState();
    _loadKids();
  }

  Future<void> _loadKids() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final auth = context.read<AuthService>();
      final token = auth.token ?? '';

      final resp = await http.get(
        Uri.parse('$baseUrl/api/parent/enfants'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (resp.statusCode != 200) {
        throw Exception('HTTP ${resp.statusCode}');
      }

      final decoded = json.decode(resp.body);

      final rawList = (decoded is Map && decoded['data'] is List)
          ? decoded['data'] as List
          : (decoded is List ? decoded : <dynamic>[]);

      final kids = rawList.map((e) {
        final m = (e as Map).cast<String, dynamic>();
        final id = (m['id'] ?? 0) as int;

        final label = (m['label'] ??
            m['full_name'] ??
            m['name'] ??
            (('${m['prenom'] ?? ''} ${m['nom'] ?? ''}').trim()))
            .toString()
            .trim();

        return SelectedChild(
          id: id,
          label: label.isEmpty ? 'Enfant #$id' : label,
        );
      }).where((c) => c.id != 0).toList();

      if (!mounted) return;
      setState(() {
        _kids = kids;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _selectChild(SelectedChild child) async {
    final store = context.read<SelectedChildStore>();
    await store.set(child);

    if (!mounted) return;

    // ✅ Maintenant, on ouvre directement l'emploi du temps
    Navigator.of(context).pushReplacementNamed(ParentSchedulePage.route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choisir un enfant')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text('Erreur: $_error'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadKids,
                child: const Text('Réessayer'),
              ),
            ],
          ),
        )
            : _kids.isEmpty
            ? const Center(child: Text('Aucun enfant trouvé.'))
            : ListView.separated(
          padding: const EdgeInsets.all(12),
          itemBuilder: (_, i) {
            final k = _kids[i];
            return ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(k.label),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _selectChild(k),
            );
          },
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemCount: _kids.length,
        ),
      ),
    );
  }
}
