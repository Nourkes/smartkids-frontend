import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/activite.dart';
import '../models/paginated_response.dart';
import '../services/activites_api.dart';
import '../services/api_service.dart' show ApiException; // pour ApiException
import 'event_create_page.dart';

class ActivitesAdminPage extends StatefulWidget {
  const ActivitesAdminPage({super.key});
  static const route = '/admin/activites';

  @override
  State<ActivitesAdminPage> createState() => _ActivitesAdminPageState();
}

class _ActivitesAdminPageState extends State<ActivitesAdminPage> {
  Future<PaginatedResponse<Activite>>? _future;
  int _page = 1;
  int _perPage = 10;
  String _search = '';

  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    setState(() {
      _future = ActivitesApi.fetchPaginated(        // <-- ancien: adminList
        page: _page,
        perPage: _perPage,
        search: _search.isEmpty ? null : _search,
      );
    });
  }

  Future<void> _delete(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: const Text('Confirmer la suppression de cette activité ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await ActivitesApi.deleteActivite(id);        // <-- ancien: remove
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Activité supprimée')));
      _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _edit(int id) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EventCreatePage(activiteId: id)),
    );
    if (changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Activités — Admin'),
        actions: [
          IconButton(
            tooltip: 'Nouvelle activité',
            onPressed: () async {
              final created = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const EventCreatePage()),
              );
              if (created == true) _load();
            },
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Rechercher par nom / description / type',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) {
                      _search = _searchCtrl.text.trim();
                      _page = 1;
                      _load();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    _search = _searchCtrl.text.trim();
                    _page = 1;
                    _load();
                  },
                  child: const Text('Rechercher'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: FutureBuilder<PaginatedResponse<Activite>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(child: Text('Erreur: ${snap.error}'));
                }
                final page = snap.data!;
                final items = page.data;
                if (items.isEmpty) {
                  return const Center(child: Text('Aucune activité'));
                }

                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Nom')),
                            DataColumn(label: Text('Type')),
                            DataColumn(label: Text('Date')),
                            DataColumn(label: Text('Heure')),
                            DataColumn(label: Text('Prix')),
                            DataColumn(label: Text('Actions')),
                          ],
                          rows: items.map((a) {
                            return DataRow(cells: [
                              DataCell(Text(a.nom)),
                              DataCell(Text(a.type ?? '-')),
                              DataCell(Text(a.dateActivite ?? '-')),
                              DataCell(Text(a.time ?? '-')),
                              DataCell(Text(a.prix ?? '-')),
                              DataCell(Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Modifier',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => _edit(a.id),
                                  ),
                                  IconButton(
                                    tooltip: 'Supprimer',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => _delete(a.id),
                                  ),
                                ],
                              )),
                            ]);
                          }).toList(),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Page ${page.currentPage} / ${page.lastPage}  •  ${page.total} éléments',
                            style: GoogleFonts.poppins(fontSize: 12),
                          ),
                          const SizedBox(width: 12),
                          IconButton(
                            onPressed: page.currentPage > 1
                                ? () {
                              _page = page.currentPage - 1;
                              _load();
                            }
                                : null,
                            icon: const Icon(Icons.chevron_left),
                          ),
                          IconButton(
                            onPressed: page.currentPage < page.lastPage
                                ? () {
                              _page = page.currentPage + 1;
                              _load();
                            }
                                : null,
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
