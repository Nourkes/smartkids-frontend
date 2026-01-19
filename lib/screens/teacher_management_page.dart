import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/educateur.dart';
import '../models/paginated_response.dart';
import '../services/api_service.dart';
import '../widgets/admin_top_bar.dart';
import 'teacher_form_page.dart';

class TeacherManagementPage extends StatefulWidget {
  const TeacherManagementPage({super.key});
  static const route = '/admin/teachers';

  @override
  State<TeacherManagementPage> createState() => _TeacherManagementPageState();
}

class _TeacherManagementPageState extends State<TeacherManagementPage> {
  // palette
  static const kPurple = Color(0xFFA19AD3);
  static const kGreen  = Color(0xFFA1D6CB);
  static const kRed    = Color(0xFFFF8383);

  final _search = TextEditingController();
  Timer? _debounce;

  final List<Educateur> _items = [];
  bool _loading = false;
  String? _error;

  int _page = 1;
  int _lastPage = 1;
  static const _perPage = 10;

  @override
  void initState() {
    super.initState();
    _fetch(reset: true);
    _search.addListener(() {
      _debounce?.cancel();
      _debounce = Timer(
        const Duration(milliseconds: 350),
            () => _fetch(reset: true),
      );
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _fetch({bool reset = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    final int page = reset ? 1 : (_page + 1);

    try {
      final PaginatedResponse<Educateur> res =
      await ApiService.getEducateursPaginated(
        page: page,
        perPage: _perPage,
        search: _search.text.trim().isEmpty
            ? null
            : _search.text.trim(),
      );

      setState(() {
        if (reset) _items.clear();
        _items.addAll(res.data);
        _page = res.currentPage;
        _lastPage = res.lastPage;
      });
    } catch (e) {
      setState(() => _error = e.toString());
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _goCreate() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const TeacherFormPage()),
    );
    if (ok == true) _fetch(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AdminTopBar(
        title: 'Gestion des Educateurs',
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: _goCreate,
        backgroundColor: kRed,
        elevation: 3,
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),

      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Rechercher par nom ou email',
                  prefixIcon:
                  const Icon(Icons.search_rounded, color: kPurple),
                  filled: true,
                  fillColor: const Color(0xFFF9F9FB),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!,
                    style: const TextStyle(color: Colors.red)),
              ),

            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 100),
                itemCount: _items.length + (_loading ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i >= _items.length) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child:
                      Center(child: CircularProgressIndicator()),
                    );
                  }

                  final t = _items[i];

                  return _TeacherCard(
                    color: i.isEven ? kGreen : kPurple,
                    teacher: t,

                    onEdit: () async {
                      final ok = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              TeacherFormPage(initial: t),
                        ),
                      );
                      if (ok == true) _fetch(reset: true);
                    },

                    onDelete: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => Dialog(
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Padding(
                            padding:
                            const EdgeInsets.fromLTRB(22, 22, 22, 18),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Supprimer l’éducateur',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Voulez-vous vraiment supprimer\n${t.displayName} ?',
                                  style: GoogleFonts.inter(
                                    fontSize: 14,
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  children: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      style: TextButton.styleFrom(
                                        foregroundColor: _TeacherManagementPageState.kPurple, // 💜 lavender
                                      ),
                                      child: Text(
                                        'Annuler',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),

                                    const Spacer(),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _TeacherManagementPageState.kRed,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        padding: const EdgeInsets.symmetric(horizontal: 22),
                                      ),
                                      onPressed: () => Navigator.pop(context, true),
                                      child: Text(
                                        'Supprimer',
                                        style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white, // ✅ BLANC
                                        ),
                                      ),
                                    ),

                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );

                      if (confirm == true) {
                        _fetch(reset: true);
                      }
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ---------- INFO ROW ---------- */

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.black45),
        const SizedBox(width: 10),
        SizedBox(
          width: 90,
          child: Text(label,
              style: GoogleFonts.inter(
                  fontSize: 13, color: Colors.black54)),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/* ---------- CARD ---------- */

class _TeacherCard extends StatelessWidget {
  const _TeacherCard({
    required this.teacher,
    required this.color,
    required this.onEdit,
    required this.onDelete,
  });

  final Educateur teacher;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final email = teacher.user?.email ?? '—';
    final phone = teacher.telephone ?? '—';
    final diplome = teacher.diplome ?? '—';
    final salaire = teacher.salaire != null
        ? '${teacher.salaire!.toStringAsFixed(0)} DT'
        : '—';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFEAEAF0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 14,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color.withOpacity(.25),
                child: Text(
                  teacher.displayName.characters.first.toUpperCase(),
                  style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: color),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(teacher.displayName,
                        style: GoogleFonts.poppins(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700)),
                    Text(diplome,
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            color: Colors.black54)),
                    Text('Salaire : $salaire',
                        style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(),
          _InfoRow(
              icon: Icons.phone_outlined,
              label: 'Téléphone',
              value: phone),
          const SizedBox(height: 8),
          _InfoRow(
              icon: Icons.email_outlined,
              label: 'Email',
              value: email),
          const SizedBox(height: 12),

          Row(
            children: [
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Modifier'),
                style: TextButton.styleFrom(
                  foregroundColor: _TeacherManagementPageState.kGreen,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Supprimer'),
                style: TextButton.styleFrom(
                  foregroundColor: _TeacherManagementPageState.kRed,),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
