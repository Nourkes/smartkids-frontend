// lib/screens/educateur/educateur_grades_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import '../../services/grades_api.dart';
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
      appBar: const EduTopBar(title: 'Saisie de notes'),
      drawer: const EduSideDrawer(),
      body: _loading ? const Center(child:CircularProgressIndicator())
          : _error!=null ? Center(child: Text(_error!))
          : Column(
        children: [
          _filters(),
          const Divider(height: 1),
          Expanded(child: _list()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Enregistrer'),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _filters(){
    return Padding(
      padding: const EdgeInsets.fromLTRB(12,10,12,8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<_Classe>(
                    isExpanded: true,
                    value: _selectedClasse,
                    items: _classes.map((c)=>DropdownMenuItem(value: c, child: Text(c.nom))).toList(),
                    onChanged: (v) async {
                      if(v==null) return;
                      setState(()=>_selectedClasse=v);
                      setState(()=>_loading=true);
                      _subjects = await _fetchSubjects(v.id);
                      _selectedSubject = _subjects.isNotEmpty ? _subjects.first : null;
                      await _loadRoster();
                      if(mounted) setState(()=>_loading=false);
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: _term,
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Sem. 1')),
                  DropdownMenuItem(value: 2, child: Text('Sem. 2')),
                ],
                onChanged: (v) async {
                  if(v==null) return;
                  setState(()=>_term=v);
                  setState(()=>_loading=true);
                  await _loadRoster();
                  if(mounted) setState(()=>_loading=false);
                },
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<_Matiere>(
                    isExpanded: true,
                    value: _selectedSubject,
                    hint: const Text('Matière'),
                    items: _subjects.map((m)=>DropdownMenuItem(value:m, child: Text(m.nom))).toList(),
                    onChanged: (m) async {
                      setState(()=>_selectedSubject=m);
                      setState(()=>_loading=true);
                      await _loadRoster();
                      if(mounted) setState(()=>_loading=false);
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(_year, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _list(){
    return ListView.separated(
      itemCount: _rows.length,
      separatorBuilder: (_, __)=> const Divider(height: 1),
      itemBuilder: (_, i){
        final r = _rows[i];
        return ListTile(
          title: Text(r.name),
          subtitle: TextField(
            decoration: const InputDecoration(
              isDense: true,
              hintText: 'Remarque (optionnel)',
              border: InputBorder.none,
            ),
            controller: r.remarkCtrl,
            onChanged: (v)=> r.remark=v,
          ),
          trailing: DropdownButton<String>(
            value: r.grade.isEmpty ? null : r.grade,
            hint: const Text('Note'),
            items: const [
              DropdownMenuItem(value:'A', child: Text('A')),
              DropdownMenuItem(value:'B', child: Text('B')),
              DropdownMenuItem(value:'C', child: Text('C')),
              DropdownMenuItem(value:'D', child: Text('D')),
            ],
            onChanged: (v)=> setState(()=> r.grade = v ?? ''),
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
