// lib/screens/educateur/educateur_grades_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import '../../services/grades_api.dart';
import '../../theme/app_colors.dart';
import '../../widgets/edu_top_bar.dart';
import '../../widgets/edu_side_drawer.dart';
class EducateurGradesPage extends StatefulWidget {
  const EducateurGradesPage({super.key});
  static const route = '/educateur/grades';
  @override
  State<EducateurGradesPage> createState() => _EducateurGradesPageState();
}

class _EducateurGradesPageState extends State<EducateurGradesPage> {
  late final EduGradesApi _api;
  bool _loading = true;
  String? _error;

  // sélections
  List<_Classe> _classes = [];
  _Classe? _selectedClasse;

  List<_Matiere> _subjects = [];
  _Matiere? _selectedSubject;

  int _term = 1;
  String _year = _computeSchoolYear();

  // roster
  List<_Row> _rows = []; // élèves + note + remarque

  @override
  void initState() {
    super.initState();
    _api = EduGradesApi(http.Client());
    _bootstrap();
  }

  static String _computeSchoolYear(){
    final now = DateTime.now();
    final start = now.month >= 9 ? now.year : now.year - 1;
    return '$start–${start+1}';
  }

  Future<void> _bootstrap() async {
    setState(()=>_loading=true);
    try{
      _classes = await _fetchClasses();
      _selectedClasse = _classes.isNotEmpty ? _classes.first : null;

      if(_selectedClasse!=null){
        _subjects = await _fetchSubjects(_selectedClasse!.id);
        _selectedSubject = _subjects.isNotEmpty ? _subjects.first : null;
        await _loadRoster();
      }
    }catch(e){ _error = e.toString(); }
    finally{ if(mounted) setState(()=>_loading=false); }
  }

  Future<List<_Classe>> _fetchClasses() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/educateur/classes');
    final r = await http.get(uri, headers: ApiConfig.headers);
    if(r.statusCode!=200) throw 'HTTP ${r.statusCode} sur /educateur/classes';
    final j = jsonDecode(utf8.decode(r.bodyBytes));
    final list = (j is Map && j['data'] is List) ? j['data'] as List : (j as List);
    return list.map((e)=>_Classe.fromAny(e)).toList();
  }

  Future<List<_Matiere>> _fetchSubjects(int classeId) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/emplois/classe/$classeId/template-active');
    final r = await http.get(uri, headers: ApiConfig.headers);
    if(r.statusCode!=200) return const [];
    final j = jsonDecode(utf8.decode(r.bodyBytes));
    final slots = (j is Map && j['slots'] is List) ? j['slots'] as List
        : (j is Map && j['data'] is Map && j['data']['slots'] is List) ? j['data']['slots'] as List
        : const [];
    final map = <int,_Matiere>{};
    for(final s in slots){
      if(s is! Map) continue;
      final m = Map<String,dynamic>.from(s);
      final id  = int.tryParse('${m['matiere_id'] ?? m['matiereId'] ?? m['id'] ?? ''}');
      final nom = (m['matiere_nom'] ?? m['matiereNom'] ?? (m['matiere']?['nom']) )?.toString();
      if(id!=null && (nom??'').isNotEmpty) map[id]=_Matiere(id, nom!);
    }
    final out = map.values.toList()..sort((a,b)=>a.nom.compareTo(b.nom));
    return out;
  }

  Future<void> _loadRoster() async {
    if(_selectedClasse==null) return;
    final list = await _api.roster(
      classeId: _selectedClasse!.id,
      matiereId: _selectedSubject?.id,
      term: _term,
      year: _year,
    );
    _rows = list.map((m)=>_Row(
      enfantId: m['enfant_id'] as int,
      name: (m['nom_complet']??'').toString(),
      grade: (m['grade']??'').toString(),
      remark: (m['remark']??'').toString(),
    )).toList();
  }

  Future<void> _save() async {
    final grades = _rows.map((r)=>{'enfant_id': r.enfantId, 'grade': r.grade.isEmpty ? 'A' : r.grade}).toList();
    final remarks = <String,String>{};
    for(final r in _rows){ if(r.remark.trim().isNotEmpty) remarks['${r.enfantId}']=r.remark.trim(); }

    setState(()=>_loading=true);
    try{
      await _api.bulkSave(
        classeId: _selectedClasse!.id,
        matiereId: _selectedSubject?.id,
        term: _term,
        year: _year,
        grades: grades,
        remarks: remarks.isEmpty ? null : remarks,
      );
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notes enregistrées')));
    }catch(e){
      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }finally{ if(mounted) setState(()=>_loading=false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: const EduTopBar(title: 'Saisie de notes'),
      drawer: const EduSideDrawer(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
        child: Text(
          _error!,
          style: const TextStyle(color: Colors.red),
        ),
      )
          : Column(
        children: [
          _filters(),
          const Divider(height: 1),
          Expanded(child: _list()),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: AppColors.divider),
                ),
              ),
              child:SizedBox(
                width: 180,
                height: 48,
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_rounded, size: 20),
                  label: const Text('Enregistrer'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.lavender,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shadowColor: AppColors.lavender.withOpacity(0.35),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  ),
                ),
              ),

            ),
          )
        ],
      ),
    );
  }


  Widget _filters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ===== LIGNE 1 =====
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: _classeDropdown()),
              const SizedBox(width: 24),
              _semesterToggle(),
            ],
          ),

          const SizedBox(height: 14),

          // ===== LIGNE 2 =====
          _matiereDropdown(),
        ],
      ),
    );
  }




  Widget _semesterToggle() {
    Widget item(String label, int value) {
      final selected = _term == value;
      return GestureDetector(
        onTap: () async {
          setState(() => _term = value);
          setState(() => _loading = true);
          await _loadRoster();
          if (mounted) setState(() => _loading = false);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 6),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 2,
                width: 24,
                color: selected ? AppColors.lavender : Colors.transparent,
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        item('S1', 1),
        item('S2', 2),
      ],
    );
  }





  Widget _classeDropdown() {
    return CleanDropdown<_Classe>(
      value: _selectedClasse,
      items: _classes,
      color: AppColors.lavender,
      labelOf: (c) => c.nom,
      onChanged: (v) async {
        setState(() => _selectedClasse = v);
        setState(() => _loading = true);
        _subjects = await _fetchSubjects(v.id);
        _selectedSubject = _subjects.isNotEmpty ? _subjects.first : null;
        await _loadRoster();
        if (mounted) setState(() => _loading = false);
      },
    );
  }



  Widget dropdownListItem({
    required String text,
    required bool selected,
    required Color highlightColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      color: selected ? highlightColor : Colors.transparent,
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
  static const List<String> _gradeItems = ['A', 'B', 'C', 'D'];



  Widget _matiereDropdown() {
    return CleanDropdown<_Matiere>(
      value: _selectedSubject,
      items: _subjects,
      color: AppColors.mint,
      labelOf: (m) => m.nom,
      onChanged: (m) async {
        setState(() => _selectedSubject = m);
        setState(() => _loading = true);
        await _loadRoster();
        if (mounted) setState(() => _loading = false);
      },
    );
  }

  Widget _list() {
    return ListView.separated(
      itemCount: _rows.length,
      separatorBuilder: (_, __) => Divider(
        height: 1,
        color: AppColors.divider,
      ),
      itemBuilder: (_, i) {
        final r = _rows[i];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  r.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
              ),

              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: r.grade.isEmpty ? null : r.grade,
                  hint: const Text(
                    'Note',
                    style: TextStyle(
                      color: AppColors.pink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.pink,
                  ),
                  style: const TextStyle(
                    color: AppColors.pink,
                    fontWeight: FontWeight.w800,
                  ),
                  dropdownColor: Colors.white,
                  items: const [
                    DropdownMenuItem(value: 'A', child: Text('A')),
                    DropdownMenuItem(value: 'B', child: Text('B')),
                    DropdownMenuItem(value: 'C', child: Text('C')),
                    DropdownMenuItem(value: 'D', child: Text('D')),
                  ],
                  onChanged: (v) => setState(() => r.grade = v ?? ''),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

}

  class _Classe{
  final int id; final String nom;
  _Classe(this.id,this.nom);
  factory _Classe.fromAny(dynamic j){
    final m = Map<String,dynamic>.from(j as Map);
    return _Classe(
      int.tryParse('${m['id']}') ?? 0,
      (m['nom'] ?? m['name'] ?? 'Classe').toString(),
    );
  }
}

class _Matiere{
  final int id; final String nom;
  _Matiere(this.id,this.nom);
}
Widget _dropdownItem({
  required String text,
  required bool selected,
  required Color highlightColor,
}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    color: selected ? highlightColor.withOpacity(0.22) : Colors.transparent,
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.black,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}


class _Row{
  final int enfantId;
  final String name;
  String grade;
  String remark;
  final TextEditingController remarkCtrl;

  _Row({
    required this.enfantId,
    required this.name,
    required this.grade,
    required this.remark,
  }): remarkCtrl = TextEditingController(text: remark);
}
Widget dropdownMenuItem({
  required String text,
  required bool selected,
  required Color highlightColor,
}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    color: selected ? highlightColor : Colors.transparent,
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.black,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
class CleanDropdown<T> extends StatelessWidget {
  final T? value;
  final List<T> items;
  final String Function(T) labelOf;
  final Color color;
  final ValueChanged<T> onChanged;

  const CleanDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.labelOf,
    required this.color,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      onSelected: onChanged,
      color: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color),
      ),
      itemBuilder: (ctx) {
        return items.map((e) {
          final selected = value == e;
          return PopupMenuItem<T>(
            value: e,
            padding: EdgeInsets.zero,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              color: selected ? color : Colors.transparent,
              child: Text(
                labelOf(e),
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        }).toList();
      },
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value == null ? '' : labelOf(value as T),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              color: color,
            ),
          ],
        ),
      ),
    );
  }
}
