// lib/screens/parent/parent_report_card_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';

class ParentReportCardPage extends StatefulWidget {
  const ParentReportCardPage({super.key});
  static const route = '/parent/report-card';

  @override
  State<ParentReportCardPage> createState() => _ParentReportCardPageState();
}

class _ParentReportCardPageState extends State<ParentReportCardPage> {
  final http.Client _http = http.Client();

  bool _loading = true;
  String? _error;

  // Sélections dynamiques
  List<_Child> _children = [];
  _Child? _current;

  int _term = 1; // Semestre
  late final String _schoolYear = _computeSchoolYear();

  // Données bulletin
  List<String> _subjects = [];
  Map<String, String> _grades = {};
  String? _remarks;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  static String _computeSchoolYear() {
    final now = DateTime.now();
    final start = now.month >= 9 ? now.year : now.year - 1;
    return '$start–${start + 1}';
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // 1) enfants du parent
      _children = await _fetchChildren();
      // on prend le premier qui a une classe
      _current = _children.firstWhere(
            (c) => c.classeId != null,
        orElse: () => _children.isNotEmpty ? _children.first : _Child.empty(),
      );

      if (_current?.id == null || _current?.classeId == null) {
        throw 'Aucun enfant affecté à une classe.';
      }

      // 2) récupérer matières + notes
      await _loadAll();
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadAll() async {
    if (_current == null || _current!.classeId == null) return;
    final subjects = await _fetchSubjects(_current!.classeId!);
    final (grades, remarks) = await _fetchReportCard(_current!.id!, _term, _schoolYear);

    // On merge : on garde l’ordre alpha des matières mais on affiche ‘—’ si pas de note
    _subjects = subjects;
    _grades = grades;
    _remarks = remarks;
  }

  Future<List<_Child>> _fetchChildren() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/parent/enfants');
    final r = await _http.get(uri, headers: ApiConfig.headers);
    if (r.statusCode != 200) throw 'HTTP ${r.statusCode} /parent/enfants';

    final body = jsonDecode(utf8.decode(r.bodyBytes));
    final list = (body is Map && body['data'] is List) ? body['data'] as List : (body as List);
    return list.map((e) => _Child.fromAny(e)).toList();
  }

  Future<List<String>> _fetchSubjects(int classeId) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/emplois/classe/$classeId/template-active');
    final r = await _http.get(uri, headers: ApiConfig.headers);
    if (r.statusCode != 200) return const [];

    final j = jsonDecode(utf8.decode(r.bodyBytes));
    final slots = (j is Map && j['slots'] is List)
        ? j['slots'] as List
        : (j is Map && j['data'] is Map && (j['data']['slots'] is List))
        ? j['data']['slots'] as List
        : const [];

    final names = <String>{};
    for (final s in slots) {
      if (s is! Map) continue;
      final m = Map<String, dynamic>.from(s);
      final n = (m['matiere_nom'] ??
          m['matiereNom'] ??
          (m['matiere'] is Map ? (m['matiere']['nom'] ?? m['matiere']['name']) : null) ??
          m['subject'])
          ?.toString()
          .trim();
      if (n != null && n.isNotEmpty) names.add(n);
    }
    final list = names.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  Future<(Map<String, String>, String?)> _fetchReportCard(int enfantId, int term, String year) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/parent/enfants/$enfantId/report-card?semester=$term&year=$year');
    final r = await _http.get(uri, headers: ApiConfig.headers);
    if (r.statusCode == 404) return (<String, String>{}, null);
    if (r.statusCode != 200) throw 'HTTP ${r.statusCode} /report-card';

    final body = jsonDecode(utf8.decode(r.bodyBytes));
    final data = (body is Map && body['data'] is Map) ? body['data'] as Map : (body as Map);

    final grades = <String, String>{};
    if (data['grades'] is Map) {
      (data['grades'] as Map).forEach((k, v) => grades[k.toString()] = v.toString());
    }
    final remarks = data['remarks']?.toString();
    return (grades, remarks);
  }

  Future<void> _changeChild(_Child child) async {
    setState(() => _loading = true);
    try {
      _current = child;
      await _loadAll();
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeTerm(int t) async {
    setState(() => _loading = true);
    try {
      _term = t;
      await _loadAll();
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        title: const Text('Report Card'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loading ? null : _bootstrap),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
        ),
      )
          : _current == null || _current!.classeId == null
          ? const Center(child: Text('Aucun enfant avec classe.'))
          : Column(
        children: [
          _topFilters(),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 9 / 18,
                child: _ReportCardBoard(
                  enfantName: _current!.name ?? '',
                  teacherName: _current!.teacherName ?? '',
                  niveau: _current!.classeName ?? '',
                  schoolYear: _schoolYear,
                  semesterLabel: 'Term $_term',
                  subjects: _subjects,
                  grades: _grades,
                  remarks: _remarks,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topFilters() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      child: Row(
        children: [
          // Choix enfant
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<_Child>(
                isExpanded: true,
                value: _current,
                items: _children
                    .map((c) => DropdownMenuItem(
                  value: c,
                  child: Text(c.name ?? 'Enfant ${c.id}'),
                ))
                    .toList(),
                onChanged: (c) {
                  if (c != null) _changeChild(c);
                },
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Choix semestre
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 1, label: Text('S1')),
              ButtonSegment(value: 2, label: Text('S2')),
            ],
            selected: {_term},
            onSelectionChanged: (s) => _changeTerm(s.first),
          ),
        ],
      ),
    );
  }
}

/* =================== UI du bulletin =================== */

class _ReportCardBoard extends StatelessWidget {
  const _ReportCardBoard({
    required this.enfantName,
    required this.teacherName,
    required this.niveau,
    required this.schoolYear,
    required this.semesterLabel,
    required this.subjects,
    required this.grades,
    required this.remarks,
  });

  final String enfantName;
  final String teacherName;
  final String niveau;
  final String schoolYear;
  final String semesterLabel;
  final List<String> subjects;
  final Map<String, String> grades;
  final String? remarks;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/report_card_bg.png',
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: Column(
              children: [
                const SizedBox(height: 6),
                const Text('REPORT CARD',
                    style: TextStyle(fontFamily: 'Inter', fontSize: 24, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(
                  (niveau.isEmpty ? 'THE PREPARATORY CLASS' : niveau.toUpperCase()),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),

                // Infos élève
                Row(
                  children: [
                    Expanded(child: _infoLine('Student Name:', enfantName)),
                    const SizedBox(width: 10),
                    Expanded(child: _infoLine('Teacher:', teacherName.isEmpty ? '—' : teacherName)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: _infoLine('Grade:', semesterLabel)),
                    const SizedBox(width: 10),
                    Expanded(child: _infoLine('School Year:', schoolYear)),
                  ],
                ),

                const SizedBox(height: 12),

                // Entête tableau
                _tableHeader(),
                const SizedBox(height: 8),

                // Lignes matières / notes
                Expanded(
                  child: ListView.separated(
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: subjects.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final s = subjects[i];
                      final g = grades[s] ?? '—';
                      return _tableRow(s, g);
                    },
                  ),
                ),

                const SizedBox(height: 12),

                _legend(),
                const SizedBox(height: 12),
                _remarksBox(remarks),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoLine(String label, String value) {
    return Row(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black87)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _tableHeader() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: const Color(0xFF9ED4C6), borderRadius: BorderRadius.circular(10)),
            child: const Text("We're learning", style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 120,
          child: Container(
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: const Color(0xFF9ED4C6), borderRadius: BorderRadius.circular(10)),
            child: const Text('Grade', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }

  Widget _tableRow(String subject, String grade) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 40,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: const Color(0xFFFFE1E8), borderRadius: BorderRadius.circular(10)),
            child: Text(subject, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 120,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: const Color(0xFFFFE1E8), borderRadius: BorderRadius.circular(10)),
            child: Text(grade, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }

  Widget _legend() {
    Widget chip(String label) => Expanded(
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFDFF3EC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF9ED4C6)),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: const Color(0xFF9ED4C6), borderRadius: BorderRadius.circular(10)),
          child: const Text('Grading System', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 8),
        Row(children: [chip('A. Excellent'), const SizedBox(width: 8), chip('C. Outstanding')]),
        const SizedBox(height: 8),
        Row(children: [chip('B. Very good'), const SizedBox(width: 8), chip('D. Satisfactory')]),
      ],
    );
  }

  Widget _remarksBox(String? remarks) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: const Color(0xFF9ED4C6), borderRadius: BorderRadius.circular(10)),
          child: const Text('Feedback and Remarks', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 8),
        Container(
          height: 90,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFFFE1E8), borderRadius: BorderRadius.circular(10)),
          child: Text((remarks == null || remarks.trim().isEmpty) ? '—' : remarks, maxLines: 4, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

/* ============ petits modèles locaux ============ */

class _Child {
  final int? id;
  final String? name;
  final int? classeId;
  final String? classeName;
  final String? teacherName;

  _Child({this.id, this.name, this.classeId, this.classeName, this.teacherName});

  factory _Child.fromAny(dynamic j) {
    final m = Map<String, dynamic>.from(j as Map);
    return _Child(
      id: int.tryParse('${m['id']}'),
      name: (m['nom_complet'] ?? m['nomComplet'] ?? m['name'] ?? '').toString(),
      classeId: m['classe_id'] is int
          ? m['classe_id'] as int
          : int.tryParse('${m['classe_id'] ?? m['classeId'] ?? (m['classe']?['id']) ?? ''}'),
      classeName: (m['classe'] is Map ? (m['classe']['nom'] ?? m['classe']['name']) : null)?.toString(),
      teacherName: (m['classe'] is Map ? (m['classe']['educateur_principal'] ?? m['classe']['teacher']) : null)
          ?.toString(),
    );
  }

  factory _Child.empty() => _Child(id: null);
}
