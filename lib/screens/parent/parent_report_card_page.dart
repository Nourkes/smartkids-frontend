// lib/screens/parent/parent_report_card_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import '../../models/child_min.dart';
import '../../theme/app_colors.dart';
import '../../widgets/child_picker_sheet.dart';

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
      _children = await _fetchChildren();
      _current = _children.firstWhere(
            (c) => c.classeId != null,
        orElse: () => _children.isNotEmpty ? _children.first : _Child.empty(),
      );

      if (_current?.id == null || _current?.classeId == null) {
        throw 'Aucun enfant affecté à une classe.';
      }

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
    final (grades, remarks) =
    await _fetchReportCard(_current!.id!, _term, _schoolYear);

    _subjects = subjects;
    _grades = grades;
    _remarks = remarks;
  }

  Future<List<_Child>> _fetchChildren() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/parent/enfants');
    final r = await _http.get(uri, headers: ApiConfig.headers);
    if (r.statusCode != 200) throw 'HTTP ${r.statusCode} /parent/enfants';

    final body = jsonDecode(utf8.decode(r.bodyBytes));
    final list = (body is Map && body['data'] is List)
        ? body['data'] as List
        : (body as List);
    return list.map((e) => _Child.fromAny(e)).toList();
  }

  Future<List<String>> _fetchSubjects(int classeId) async {
    final uri = Uri.parse(
        '${ApiConfig.baseUrl}/emplois/classe/$classeId/template-active');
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
          (m['matiere'] is Map
              ? (m['matiere']['nom'] ?? m['matiere']['name'])
              : null) ??
          m['subject'])
          ?.toString()
          .trim();
      if (n != null && n.isNotEmpty) names.add(n);
    }

    final list = names.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  Future<(Map<String, String>, String?)> _fetchReportCard(
      int enfantId, int term, String year) async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/parent/enfants/$enfantId/report-card?semester=$term&year=$year',
    );
    final r = await _http.get(uri, headers: ApiConfig.headers);
    if (r.statusCode == 404) return (<String, String>{}, null);
    if (r.statusCode != 200) throw 'HTTP ${r.statusCode} /report-card';

    final body = jsonDecode(utf8.decode(r.bodyBytes));
    final data = (body is Map && body['data'] is Map)
        ? body['data'] as Map
        : (body as Map);

    final grades = <String, String>{};
    if (data['grades'] is Map) {
      (data['grades'] as Map).forEach((k, v) {
        grades[k.toString()] = v.toString();
      });
    }
    final remarks = data['remarks']?.toString();
    return (grades, remarks);
  }

  Future<void> _changeChild(_Child child) async {
    setState(() {
      _loading = true;
      _error = null;
    });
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
    if (_term == t) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _term = t;
      await _loadAll();
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ✅ Sélecteur enfant (BottomSheet) inchangé


  // ✅ BARRE MINIMALE "comme ton screenshot" (pas de cadre)
  PreferredSizeWidget _minimalControlsUnderTitle() {
    final name = (_current?.name ?? 'Choisir un enfant').trim();

    return PreferredSize(
      preferredSize: const Size.fromHeight(44),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: () async {
                  final selected = await showChildPickerBottomSheet(
                    context: context,
                    children: _children
                        .where((c) => c.id != null)
                        .map(
                          (c) => ChildMin(
                        id: c.id!,
                        name: c.name ?? '',
                        classeId: null,
                        classeName: null,
                      ),
                    )
                        .toList(),
                    selectedId: _current?.id,
                  );

                  if (selected == null) return;

                  final child = _children.firstWhere(
                        (c) => c.id == selected.id,
                  );

                  await _changeChild(child);
                },
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                  child: Row(
                    children: [
                      // ✅ même icône enfant partout
                      Image.asset(
                        'assets/icons/enfant.png',
                        width: 24,
                        height: 24,
                        color: AppColors.lavender,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          name.isEmpty ? 'Choisir un enfant' : name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 23,
                        color: AppColors.lavender,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            _SemesterUnderlineToggle(
              value: _term,
              onChanged: _changeTerm,
            ),
          ],
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(
            Icons.chevron_left_rounded, // ✅ chevron simple
            size: 30,
            color: AppColors.pink,      // ✅ rose
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),

        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Bulletin',
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: AppColors.pink, // ✅ rose
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh_rounded,      // ✅ version moderne
              color: Colors.black38,      // ✅ gris clair
              size: 24,
            ),
            onPressed: _loading ? null : _bootstrap,
          ),
        ],

        // ✅ la barre "enfant + semestre" juste sous le titre
        bottom: (_loading || _error != null) ? null : _minimalControlsUnderTitle(),
      ),

      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red),
          ),
        ),
      )
          : _current == null || _current!.classeId == null
          ? const Center(child: Text('Aucun enfant avec classe.'))
          : Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: _ReportCardBoard(
          enfantName: _current!.name ?? '',
          niveau: _current!.classeName ?? '',
          schoolYear: _schoolYear,
          semesterLabel: 'Term $_term',
          subjects: _subjects,
          grades: _grades,
          remarks: _remarks,
        ),
      ),
    );
  }
}

/* =================== Toggle Semestre (sans cadre) =================== */

class _SemesterUnderlineToggle extends StatelessWidget {
  const _SemesterUnderlineToggle({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget item(String label, int v) {
      final selected = value == v;

      return InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => onChanged(v),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                  fontSize: 13,
                  color: selected ? Colors.black87 : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                height: 2.5,
                width: 18,
                decoration: BoxDecoration(
                  color: selected ? AppColors.lavender : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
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
        const SizedBox(width: 6),
        item('S2', 2),
      ],
    );
  }
}

/* =================== UI du bulletin =================== */

class _ReportCardBoard extends StatelessWidget {
  const _ReportCardBoard({
    required this.enfantName,
    required this.niveau,
    required this.schoolYear,
    required this.semesterLabel,
    required this.subjects,
    required this.grades,
    required this.remarks,
  });

  final String enfantName;
  final String niveau;
  final String schoolYear;
  final String semesterLabel;
  final List<String> subjects;
  final Map<String, String> grades;
  final String? remarks;

  @override
  @override
  Widget build(BuildContext context) {
    const r = 26.0;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r),
        clipBehavior: Clip.antiAlias, // ✅ coins identiques partout
        child: Container(
          // ✅ background blanc + image RESPONSIVE (ancrée)
          decoration: const BoxDecoration(
            color: Colors.white,
            image: DecorationImage(
              image: AssetImage('assets/images/report_card_bg.png'),
              fit: BoxFit.cover,               // garde le style "fond"
              alignment: Alignment.topLeft,    // ✅ évite de perdre les dessins en haut/gauche
              filterQuality: FilterQuality.high,
            ),
          ),

          // petit voile pour garder le texte lisible (optionnel)
          child: Container(
            color: Colors.white.withOpacity(0.03),

            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Text(
                      'REPORT CARD',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'LuckiestGuy',
                        color: AppColors.lavender,
                        fontSize: 34,          // 🔥 PLUS GRAND
                        fontWeight: FontWeight.w400,
                        letterSpacing: 2.0,    // 🔥 effet large kids
                        height: 1.1,
                        shadows: const [
                          Shadow(
                            color: Color(0x22000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(
                    width: double.infinity,
                    child: Text(
                      (niveau.isEmpty
                          ? 'THE PREPARATORY CLASS'
                          : niveau.toUpperCase()),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'LuckiestGuy',
                        fontSize: 22,        // 🔥 PLUS GRAND
                        fontWeight: FontWeight.w400,
                        letterSpacing: 1.8,  // 🔥 même feeling que REPORT CARD
                        height: 1.1,
                        color: Colors.black87,
                      ),
                    ),
                  ),



                  const SizedBox(height: 14),

                  // ✅ teacher supprimé (comme tu voulais)
                  Row(
                    children: [
                      Expanded(
                        child: _linedField(
                          'Student Name:',
                          enfantName.isEmpty ? '—' : enfantName,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: _linedField('School Year:', schoolYear)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _linedField('Grade:', semesterLabel)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _linedField(
                          'Level:',
                          niveau.isEmpty ? '—' : niveau,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),
                  _tableHeader(),
                  const SizedBox(height: 10),

                  Expanded(
                    child: Scrollbar(
                      thumbVisibility: true,
                      child: ListView.separated(
                        padding: EdgeInsets.zero,
                        physics: const BouncingScrollPhysics(),
                        itemCount: subjects.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final s = subjects[i];
                          final g = grades[s] ?? '—';
                          return _tableRow(s, g);
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),
                  _gradingSystem(),
                  const SizedBox(height: 12),
                  _remarksBox(remarks),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }


  Widget _linedField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.black87),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.only(bottom: 4),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.divider, width: 1.3)),
          ),
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black87),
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
            decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(5)),
            child: const Text("We're learning", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 120,
          child: Container(
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(5)),
            child: const Text('Grade', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          ),
        ),
      ],
    );
  }

  Widget _tableRow(String subject, String grade) {
    const rowBg = Color(0xFFFFDEE6);
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 40,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: rowBg, borderRadius: BorderRadius.circular(5)),
            child: Text(
              subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 120,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: rowBg, borderRadius: BorderRadius.circular(5)),
            child: Text(grade, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          ),
        ),
      ],
    );
  }

  Widget _gradingSystem() {
    const blockBg = Color(0xFFFFDEE6);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(5)),
          child: const Text('Grading System', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(color: blockBg, borderRadius: BorderRadius.circular(5)),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('A. Excellent', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                    SizedBox(height: 8),
                    Text('B. Very good', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  ],
                ),
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('C. Outstanding', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                    SizedBox(height: 8),
                    Text('D. Satisfactory', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _remarksBox(String? remarks) {
    const blockBg = Color(0xFFFFDEE6);
    final isEmpty = remarks == null || remarks.trim().isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(5)),
          child: const Text('Feedback and Remarks', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
        ),
        const SizedBox(height: 8),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: isEmpty ? 70 : 110,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: blockBg, borderRadius: BorderRadius.circular(5)),
          child: Align(
            alignment: Alignment.topLeft,
            child: Text(
              isEmpty ? '—' : remarks!,
              maxLines: isEmpty ? 1 : 5,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

/* ============ Modèle local ============ */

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
