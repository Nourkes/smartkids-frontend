import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';

import '../../config/api_config.dart';
import '../../services/api_client.dart';
import '../../models/parent_model.dart';
import 'parent_schedule_page.dart'; // pour ParentScheduleArgs + route

class ParentChildPickerPage extends StatefulWidget {
  const ParentChildPickerPage({super.key});
  static const route = '/parent/select-child';

  @override
  State<ParentChildPickerPage> createState() => _ParentChildPickerPageState();
}

class _ParentChildPickerPageState extends State<ParentChildPickerPage> {
  final ApiClient _client = ApiClient();
  bool _loading = false;
  String? _error;
  List<EnfantSummary> _children = [];

  @override
  void initState() {
    super.initState();
    _fetchChildren();
  }

  Future<void> _fetchChildren() async {
    setState(() { _loading = true; _error = null; });

    try {
      if (!ApiConfig.isLoggedIn) {
        throw Exception('Vous devez être connecté.');
      }

      // 👉 bonne route selon tes routes Laravel
      final resp = await _client
          .get('parent/enfants')              // <-- ICI
          .timeout(ApiConfig.timeout);

      final status = resp.statusCode;
      final obj = jsonDecode(utf8.decode(resp.bodyBytes));

      if (status < 200 || status >= 300) {
        final msg = (obj is Map && obj['message'] != null)
            ? obj['message'].toString()
            : 'Erreur serveur ($status)';
        throw Exception(msg);
      }

      // certaines API renvoient { data: [...] }, d’autres directement [...]
      final data = (obj is Map && obj['data'] != null) ? obj['data'] : obj;
      final list = (data is List) ? data : (data is Map ? data['enfants'] : null);

      if (list is! List) {
        throw Exception("Réponse inattendue: pas de liste 'enfants'.");
      }

      _children = list
          .whereType<Map>()
          .map((e) => EnfantSummary.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      setState(() {});
    } on TimeoutException {
      setState(() => _error =
      "Timeout après ${ApiConfig.timeout.inSeconds}s. Vérifie que l’API est bien sur http://10.0.2.2:8000 depuis l’émulateur.");
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }


  String _initials(EnfantSummary e) {
    final p = e.prenom.isNotEmpty ? e.prenom[0].toUpperCase() : '';
    final n = e.nom.isNotEmpty ? e.nom[0].toUpperCase() : '';
    return (p + n).isEmpty ? '?' : p + n;
  }

  @override
  Widget build(BuildContext context) {
    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
        ? _ErrorView(message: _error!, onRetry: _fetchChildren)
        : _children.isEmpty
        ? const _EmptyView()
        : RefreshIndicator(
      onRefresh: _fetchChildren,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: _children.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final child = _children[i];
          return Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            elevation: 1.5,
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              leading: CircleAvatar(
                radius: 22,
                backgroundColor:
                const Color(0xFFA19AD3).withOpacity(0.25),
                child: Text(
                  _initials(child),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF5C59A8),
                  ),
                ),
              ),
              title: Text(
                child.nomComplet,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Inter',
                ),
              ),
              subtitle: Text(
                child.classeId != null
                    ? 'Classe #${child.classeId}'
                    : 'Classe non assignée',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.black54,
                  fontFamily: 'Inter',
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).pushNamed(
                  ParentSchedulePage.route,
                  arguments: ParentScheduleArgs(
                    enfants: _children,
                    initialChild: child,
                  ),
                );
              },
            ),
          );
        },
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Choisir un enfant',
          style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        elevation: 0.5,
      ),
      body: body,
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.child_care, size: 48, color: Colors.black26),
            SizedBox(height: 12),
            Text(
              'Aucun enfant associé à ce compte.',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'Inter', fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: 'Inter')),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}
