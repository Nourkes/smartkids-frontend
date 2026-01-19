// lib/screens/student_management_page.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smartkids_clean/models/paginated_response.dart';
// ✅ chemin CORRECT vers ta page d’inscription
import 'package:smartkids_clean/screens/FormulaireInscriptionPage.dart';

import 'package:smartkids_clean/models/enfant.dart';
import 'package:smartkids_clean/services/api_service.dart';

import '../theme/app_colors.dart';
import 'package:smartkids_clean/models/parent_model.dart';

class StudentManagementPage extends StatefulWidget {
  const StudentManagementPage({super.key});
  static const route = '/admin/students';

  @override
  State<StudentManagementPage> createState() => _StudentManagementPageState();
}

class _StudentManagementPageState extends State<StudentManagementPage> {
  // Palette
  static const kPurple = Color(0xFFA19AD3);
  static const kPink   = Color(0xFFFF8383);
  static const kGrey   = Color(0xFFE1E1E1);
  final Map<int, ParentModel> _parentsById = {};

  // Données back
  final List<Enfant> _rows = [];
  final Set<int> _selectedIds = {};

  // UI
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  bool _loading = false;
  String? _error;

  // Pagination back
  int _page = 1;
  static const int _perPage = 5;
  int _lastPage = 1;

  @override
  void initState() {
    super.initState();
    _fetch(page: 1);
    _searchCtrl.addListener(_onSearchChange);
  }

  @override
  void dispose() {
    _searchCtrl.removeListener(_onSearchChange);
    _searchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChange() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _fetch(page: 1));
  }

// lib/screens/student_management_page.dart - Section _fetch mise à jour

  Future<void> _fetch({required int page}) async {
    setState(() { _loading = true; _error = null; });
    try {
      // ✅ Utiliser la nouvelle méthode avec pagination
      final res = await ApiService.getEnfants(
        page: page,
        perPage: _perPage,
        search: _searchCtrl.text.trim().isEmpty ? null : _searchCtrl.text.trim(),
        withParents: true, // Pour récupérer les données des parents
        withClasse: true,  // Pour récupérer les données des classes
      );
      final Set<int> parentIds = {};

      for (final e in res.data) {
        if (e.parents != null) {
          for (final p in e.parents!) {
            parentIds.add(p.id);
          }
        }
      }

      for (final pid in parentIds) {
        if (!_parentsById.containsKey(pid)) {
          try {
            _parentsById[pid] = await ApiService.getParent(pid);
          } catch (_) {}
        }
      }

      setState(() {
        _rows
          ..clear()
          ..addAll(res.data);
        _page = res.currentPage;
        _lastPage = res.lastPage;
        _selectedIds.clear();
      });

    } catch (e) {
      setState(() => _error = e.toString());
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'))
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deleteEnfant(Enfant e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer cet élève ?'),
        content: Text('Cette action supprimera ${e.prenom} ${e.nom}.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kPink),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await ApiService.deleteEnfant(e.id!);
      _fetch(page: _page);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Suppression impossible: $e')));
    }
  }

  String _fmt(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yy = d.year.toString().padLeft(4, '0');
    return '$dd-$mm-$yy';
  }
  Future<ParentModel?> _loadParent(int? parentId) async {
    if (parentId == null) return null;
    try {
      return await ApiService.getParent(parentId);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final headerText = GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w400, color: Colors.black87);
    final cellText   = GoogleFonts.inter(fontSize: 12.7, fontWeight: FontWeight.w600, color: const Color(0xFFA0A0A0));

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      body: SafeArea(
        child: Column(
          children: [
            // ─── Title bar
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // ⬅️ CHEVRON (GAUCHE)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(
                          Icons.chevron_left_rounded,
                          size: 30,
                          color: AppColors.pink,
                        ),
                      ),
                    ),

                    // 🟣 TITRE CENTRÉ (COMME AdminTopBar)
                    Text(
                      'Gestion des Enfant',
                      style: GoogleFonts.outfit(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.pink,
                      ),
                    ),

                    // ⏳ LOADING À DROITE (OPTIONNEL)
                    if (_loading)
                      const Align(
                        alignment: Alignment.centerRight,
                        child: SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                  ],
                ),
              ),
            ),


            // ─── Search + tools
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 217, height: 29,
                    child: TextField(
                      controller: _searchCtrl,
                      style: GoogleFonts.inter(fontSize: 12, color: Colors.black87),
                      decoration: InputDecoration(
                        hintText: 'Search by Name or ID.',
                        hintStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w400, color: const Color(0xFF8E8D93)),
                        prefixIcon: const Icon(Icons.search_rounded, size: 18, color: Color(0xFF8E8D93)),
                        isDense: true, filled: true, fillColor: const Color(0xFFF5F4F9),
                        contentPadding: EdgeInsets.zero,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                ],
              ),
            ),

            // ─── Table
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: kGrey),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Scrollbar(
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 1050),
                        child: SingleChildScrollView(
                          child: DataTable(
                            // ✅ remplacer MaterialStatePropertyAll déprécié
                            headingRowColor: const WidgetStatePropertyAll(Color(0x5CA19AD3)),
                            dataRowColor: WidgetStateProperty.resolveWith(
                                  (states) => states.contains(WidgetState.selected)
                                  ? const Color(0x2DA19AD3)
                                  : Colors.transparent,
                            ),
                            headingTextStyle: headerText,
                            dataTextStyle: cellText,
                            columns: const [
                              DataColumn(label: SizedBox(width: 28)),
                              DataColumn(label: Text('Nom de l’enfant')),
                              DataColumn(label: Text('Classe')),
                              DataColumn(label: Text('Sexe')),
                              DataColumn(label: Text('Date de naissance')),
                              DataColumn(label: Text('Parent')),
                              DataColumn(label: Text('Allergies')),
                              DataColumn(label: Text('Remarque médicale')),
                              DataColumn(
                                label: SizedBox(
                                  width: 120,
                                  child: Text(
                                    'Contact d’urgence',
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              DataColumn(
                                label: SizedBox(
                                  width: 130,
                                  child: Text(
                                    'Téléphone urgence',
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),

                              DataColumn(label: Text('Actions')),
                            ],

                            rows: _rows.map((e) {
                              final isSelected = e.id != null && _selectedIds.contains(e.id);

                              final parent = e.parents?.isNotEmpty == true ? e.parents!.first : null;
                              final parentFull =
                              (parent?.id != null) ? _parentsById[parent!.id!] : null;

                              final parentName = parent?.nomComplet ?? '—';
                              final className = e.classe?.niveau ?? '—';

                              final sex = (e.sexe == 'garçon')
                                  ? 'Garçon'
                                  : (e.sexe == 'fille' ? 'Fille' : e.sexe ?? '—');

                              return DataRow(
                                cells: [
                                  DataCell(_TinyCheckbox(
                                    value: isSelected,
                                    onChanged: (v) {
                                      if (e.id == null) return;
                                      setState(() {
                                        v ? _selectedIds.add(e.id!) : _selectedIds.remove(e.id);
                                      });
                                    },
                                  )),
                                  DataCell(Text('${e.prenom} ${e.nom}')),
                                  DataCell(Text(className)),
                                  DataCell(Text(sex)),
                                  DataCell(Text(_fmt(e.dateNaissance))),
                                  DataCell(Text(parentName)),
                                  DataCell(Text(e.allergies ?? '—')),
                                  DataCell(Text(e.remarquesMedicales ?? '—')),
                                  DataCell(Text(e.contactUrgenceNom ?? '—')),
                                  DataCell(Text(e.contactUrgenceTelephone ?? '—')),

                                  DataCell(Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined),
                                        onPressed: () async {
                                          final updated = await Navigator.push<Enfant>(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => FormulaireInscriptionPage(enfant: e),
                                            ),
                                          );
                                          if (updated != null) {
                                            await _fetch(page: _page);
                                          }
                                        },
                                      ),
                                      IconButton(
                                        tooltip: 'Supprimer',
                                        icon: const Icon(Icons.delete_outline, color: kPink),
                                        onPressed: () => _deleteEnfant(e),
                                      ),
                                    ],
                                  )),
                                ],
                              );
                            }).toList(),


                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ─── Pagination
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: _Pagination(
                page: _page,
                pageCount: _lastPage,
                onChanged: (p) => _fetch(page: p),
              ),
            ),

            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
          ],
        ),
      ),
    );
  }
}

/* =============================== Widgets =============================== */

class _ToolChip extends StatelessWidget {
  const _ToolChip({required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  static const kPurple = _StudentManagementPageState.kPurple;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        height: 29,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: kPurple.withOpacity(.36)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: kPurple),
            const SizedBox(width: 6),
            Text(label, style: GoogleFonts.inter(fontSize: 12, color: kPurple)),
          ],
        ),
      ),
    );
  }
}

class _TinyCheckbox extends StatelessWidget {
  const _TinyCheckbox({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final borderColor = const Color(0xFFAFAFAF);
    final fillColor = value ? _StudentManagementPageState.kPurple : const Color(0xFFEFEFEF);
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        width: 19, height: 19,
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: value ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : const SizedBox.shrink(),
      ),
    );
  }
}

class _Pagination extends StatelessWidget {
  const _Pagination({required this.page, required this.pageCount, required this.onChanged});
  final int page;
  final int pageCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    List<int> numbers() {
      if (pageCount <= 7) return List.generate(pageCount, (i) => i + 1);
      if (page <= 4) return [1, 2, 3, 4, 5, -1, pageCount];
      if (page >= pageCount - 3) return [1, -1, pageCount - 4, pageCount - 3, pageCount - 2, pageCount - 1, pageCount];
      return [1, -1, page - 1, page, page + 1, -1, pageCount];
    }

    Widget pill(String text, {bool active = false, VoidCallback? onTap}) {
      return InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          height: 21,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? _StudentManagementPageState.kPurple.withOpacity(.25) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _StudentManagementPageState.kPurple.withOpacity(.36)),
          ),
          child: Text(
            text,
            style: GoogleFonts.inter(
                fontSize: 12, fontWeight: FontWeight.w600,
                color: active ? _StudentManagementPageState.kPurple : Colors.black87),
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(visualDensity: VisualDensity.compact,
            onPressed: page > 1 ? () => onChanged(page - 1) : null,
            icon: const Icon(Icons.chevron_left)),
        const SizedBox(width: 4),
        ...numbers().map((n) => n == -1
            ? Padding(padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text('…', style: GoogleFonts.inter(fontSize: 12)))
            : Padding(padding: const EdgeInsets.symmetric(horizontal: 3),
            child: pill(n.toString(), active: n == page, onTap: () => onChanged(n)))),
        const SizedBox(width: 4),
        IconButton(visualDensity: VisualDensity.compact,
            onPressed: page < pageCount ? () => onChanged(page + 1) : null,
            icon: const Icon(Icons.chevron_right)),
      ],
    );
  }
}
