// lib/screens/parent_management_page.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/parent_model.dart';
import '../services/api_service.dart';

class ParentManagementPage extends StatefulWidget {
  const ParentManagementPage({super.key});
  static const route = '/admin/parents';

  @override
  State<ParentManagementPage> createState() => _ParentManagementPageState();
}

class _ParentManagementPageState extends State<ParentManagementPage> {
  // Palette
  static const kPurple = Color(0xFFA19AD3);
  static const kPink   = Color(0xFFFF8383);
  static const kGrey   = Color(0xFFE1E1E1);

  // Données
  final List<ParentModel> _all = [];   // data complète (fetch)
  final List<ParentModel> _rows = [];  // page courante filtrée
  final Set<int> _selectedIds = {};

  // UI
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _debounce;
  bool _loading = false;
  String? _error;

  // Pagination (locale)
  int _page = 1;
  static const int _perPage = 8;
  int _lastPage = 1;

  @override
  void initState() {
    super.initState();
    _fetch();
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
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _page = 1;
      _applyFilterPaginate();
    });
  }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });
    try {
      final list = await ApiService.getParents();
      setState(() {
        _all..clear()..addAll(list);
        _page = 1;
        _applyFilterPaginate();
        _selectedIds.clear();
      });
    } catch (e) {
      setState(() => _error = e.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilterPaginate() {
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _all
        : _all.where((p) {
      final id = p.id?.toString() ?? '';
      final name = p.user?.name?.toLowerCase() ?? '';
      final email = p.user?.email?.toLowerCase() ?? '';
      return id.contains(q) || name.contains(q) || email.contains(q);
    }).toList();

    final count = filtered.length;
    _lastPage = (count / _perPage).ceil().clamp(1, 9999);
    final start = (_page - 1) * _perPage;
    final end = (start + _perPage).clamp(0, count);
    _rows
      ..clear()
      ..addAll(filtered.sublist(start.clamp(0, count), end));
    setState(() {});
  }

  Future<void> _deleteParent(ParentModel p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer ce parent ?'),
        content: Text('Cette action supprimera ${p.user?.name ?? "Parent #${p.id}"}'),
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
      await ApiService.deleteParent(p.id!);
      await _fetch();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Suppression impossible: $e')),
      );
    }
  }

  Future<void> _editParent(ParentModel p) async {
    final updated = await showDialog<ParentModel>(
      context: context,
      builder: (_) => _ParentEditDialog(parent: p),
    );
    if (updated != null) {
      // On remplace en mémoire et on rafraîchit la vue.
      final idx = _all.indexWhere((x) => x.id == updated.id);
      if (idx != -1) _all[idx] = updated;
      _applyFilterPaginate();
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
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_ios_new_rounded)),
                  Text('Parent Management',
                      style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w700, color: kPurple)),
                  const Spacer(),
                  if (_loading) const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                ],
              ),
            ),

            // ─── Search + tools
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 260, height: 32,
                    child: TextField(
                      controller: _searchCtrl,
                      style: GoogleFonts.inter(fontSize: 12, color: Colors.black87),
                      decoration: InputDecoration(
                        hintText: 'Search by ID, name or email',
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
                  _ToolChip(
                    label: 'Rafraîchir',
                    icon: Icons.refresh_rounded,
                    onTap: _fetch,
                  ),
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
                        constraints: const BoxConstraints(minWidth: 1200),
                        child: SingleChildScrollView(
                          child: DataTable(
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
                              DataColumn(label: Text('ID')),
                              DataColumn(label: Text('Name')),
                              DataColumn(label: Text('Email')),
                              DataColumn(label: Text('Profession')),
                              DataColumn(label: Text('Téléphone')),
                              DataColumn(label: Text('Adresse')),
                              DataColumn(label: Text('Urgence Nom')),
                              DataColumn(label: Text('Urgence Tel')),
                              DataColumn(label: Text('Enfants IDs')),
                              DataColumn(label: Text('Action')),
                            ],
                            rows: _rows.map((p) {
                              final isSelected = p.id != null && _selectedIds.contains(p.id);
                              final enfantsIds = (p.enfants ?? const <EnfantSummary>[])
                                  .map((e) => e.id.toString()).join(', ');
                              return DataRow(
                                selected: isSelected,
                                onSelectChanged: (v) {
                                  if (p.id == null) return;
                                  setState(() {
                                    v == true ? _selectedIds.add(p.id!) : _selectedIds.remove(p.id);
                                  });
                                },
                                cells: [
                                  DataCell(_TinyCheckbox(
                                    value: isSelected,
                                    onChanged: (v) {
                                      if (p.id == null) return;
                                      setState(() {
                                        v ? _selectedIds.add(p.id!) : _selectedIds.remove(p.id);
                                      });
                                    },
                                  )),
                                  DataCell(Text(p.id?.toString() ?? '—')),
                                  DataCell(Text(p.user?.name ?? '—')),
                                  DataCell(Text(p.user?.email ?? '—')),
                                  DataCell(Text(p.profession ?? '—')),
                                  DataCell(Text(p.telephone ?? '—')),
                                  DataCell(Text(p.adresse ?? '—')),
                                  DataCell(Text(p.contactUrgenceNom ?? '—')),
                                  DataCell(Text(p.contactUrgenceTelephone ?? '—')),
                                  DataCell(Text(enfantsIds.isEmpty ? '—' : enfantsIds)),
                                  DataCell(Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Modifier',
                                        icon: const Icon(Icons.edit_outlined),
                                        onPressed: () => _editParent(p),
                                      ),
                                      IconButton(
                                        tooltip: 'Supprimer',
                                        icon: const Icon(Icons.delete_outline, color: kPink),
                                        onPressed: () => _deleteParent(p),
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

            // ─── Pagination locale
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: _Pagination(
                page: _page,
                pageCount: _lastPage,
                onChanged: (p) {
                  setState(() => _page = p);
                  _applyFilterPaginate();
                },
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

/* =============================== Dialog d’édition =============================== */

class _ParentEditDialog extends StatefulWidget {
  const _ParentEditDialog({required this.parent});
  final ParentModel parent;

  @override
  State<_ParentEditDialog> createState() => _ParentEditDialogState();
}

class _ParentEditDialogState extends State<_ParentEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _telephone;
  late final TextEditingController _profession;
  late final TextEditingController _adresse;
  late final TextEditingController _urgenceNom;
  late final TextEditingController _urgenceTel;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _telephone   = TextEditingController(text: widget.parent.telephone ?? '');
    _profession  = TextEditingController(text: widget.parent.profession ?? '');
    _adresse     = TextEditingController(text: widget.parent.adresse ?? '');
    _urgenceNom  = TextEditingController(text: widget.parent.contactUrgenceNom ?? '');
    _urgenceTel  = TextEditingController(text: widget.parent.contactUrgenceTelephone ?? '');
  }

  @override
  void dispose() {
    _telephone.dispose();
    _profession.dispose();
    _adresse.dispose();
    _urgenceNom.dispose();
    _urgenceTel.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final updated = await ApiService.updateParent(
        widget.parent.id!,
        ParentModel(
          id: widget.parent.id,
          userId: widget.parent.userId,
          telephone: _telephone.text.trim(),
          adresse: _adresse.text.trim().isEmpty ? null : _adresse.text.trim(),
          profession: _profession.text.trim().isEmpty ? null : _profession.text.trim(),
          contactUrgenceNom: _urgenceNom.text.trim().isEmpty ? null : _urgenceNom.text.trim(),
          contactUrgenceTelephone: _urgenceTel.text.trim().isEmpty ? null : _urgenceTel.text.trim(),
          user: widget.parent.user,           // lu seule, non modifié ici
          enfants: widget.parent.enfants,     // lu seule
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Échec mise à jour: $e')));
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600);
    return AlertDialog(
      title: const Text('Modifier le parent'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(alignment: Alignment.centerLeft, child: Text('Nom', style: label)),
              Align(alignment: Alignment.centerLeft, child: Text(widget.parent.user?.name ?? '—')),
              const SizedBox(height: 8),
              Align(alignment: Alignment.centerLeft, child: Text('Email', style: label)),
              Align(alignment: Alignment.centerLeft, child: Text(widget.parent.user?.email ?? '—')),
              const SizedBox(height: 12),
              TextFormField(
                controller: _telephone,
                decoration: const InputDecoration(labelText: 'Téléphone'),
                keyboardType: TextInputType.phone,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Requis' : null,
              ),
              TextFormField(
                controller: _profession,
                decoration: const InputDecoration(labelText: 'Profession'),
              ),
              TextFormField(
                controller: _adresse,
                decoration: const InputDecoration(labelText: 'Adresse'),
              ),
              TextFormField(
                controller: _urgenceNom,
                decoration: const InputDecoration(labelText: 'Nom contact urgence'),
              ),
              TextFormField(
                controller: _urgenceTel,
                decoration: const InputDecoration(labelText: 'Téléphone contact urgence'),
                keyboardType: TextInputType.phone,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Enregistrer'),
        ),
      ],
    );
  }
}

/* =============================== Widgets utilitaires =============================== */

class _ToolChip extends StatelessWidget {
  const _ToolChip({required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  static const kPurple = _ParentManagementPageState.kPurple;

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
          border: Border.all(color: kPurple.withValues(alpha: .36)), // withOpacity -> withValues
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
    final fillColor = value ? _ParentManagementPageState.kPurple : const Color(0xFFEFEFEF);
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
            color: active ? _ParentManagementPageState.kPurple.withValues(alpha: .25) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _ParentManagementPageState.kPurple.withValues(alpha: .36)),
          ),
          child: Text(
            text,
            style: GoogleFonts.inter(
                fontSize: 12, fontWeight: FontWeight.w600,
                color: active ? _ParentManagementPageState.kPurple : Colors.black87),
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
