import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/educateur.dart';
import '../models/paginated_response.dart';
import '../services/api_service.dart';
import 'teacher_form_page.dart';
import 'teacher_profile_page.dart';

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
      _debounce = Timer(const Duration(milliseconds: 350), () => _fetch(reset: true));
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
    setState(() { _loading = true; _error = null; });
    final int page = reset ? 1 : (_page + 1);

    try {
      final PaginatedResponse<Educateur> res = await ApiService.getEducateursPaginated(
        page: page,
        perPage: _perPage,
        search: _search.text.trim().isEmpty ? null : _search.text.trim(),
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
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _goCreate() async {
    final ok = await Navigator.push<bool>(
      context, MaterialPageRoute(builder: (_) => const TeacherFormPage()),
    );
    if (ok == true) _fetch(reset: true);
  }

  Future<void> _openDetails(Educateur t) async {
    // on récupère la version détaillée (email…)
    Educateur full = t;
    try { full = await ApiService.getEducateur(t.id); } catch (_) {}
    final changed = await Navigator.push<bool>(
      context, MaterialPageRoute(builder: (_) => TeacherProfilePage(teacher: full)),
    );
    if (changed == true) _fetch(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    final title = GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 20, color: kPurple);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white, elevation: 0,
        title: Text('Instructors', style: title),
        actions: [
          IconButton(onPressed: _goCreate, icon: const Icon(Icons.add_circle_outline)),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _goCreate,
        backgroundColor: kPurple,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // search
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Search name, email…',
                  prefixIcon: const Icon(Icons.search),
                  filled: true, fillColor: const Color(0xFFF5F4F9),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),

            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),

            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _fetch(reset: true),
                child: NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n.metrics.pixels >= n.metrics.maxScrollExtent - 120 &&
                        !_loading && _page < _lastPage) {
                      _fetch(); // charge page suivante
                    }
                    return false;
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 100),
                    itemCount: _items.length + (_loading ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i >= _items.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final t = _items[i];
                      return _TeacherCard(
                        color: i.isEven ? kGreen : kPurple,
                        teacher: t,
                        onTap: () => _openDetails(t),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/* ---------- Carte enseignant ---------- */

class _TeacherCard extends StatelessWidget {
  const _TeacherCard({
    required this.teacher,
    required this.onTap,
    required this.color,
  });

  final Educateur teacher;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final subtitle = (teacher.diplome ?? teacher.diplome ?? '—');
    final email = teacher.user?.email ?? '—';
    final phone = teacher.telephone ??  '—';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 6)),
          ],
          border: Border.all(color: const Color(0xFFE8E8EF)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // avatar
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(.25),
              ),
              child: const Icon(Icons.person, color: Colors.black54),
            ),
            const SizedBox(width: 12),

            // texts
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(teacher.displayName,
                      style: GoogleFonts.poppins(fontSize: 15.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: GoogleFonts.inter(fontSize: 12.5, color: Colors.black54)),
                  const SizedBox(height: 8),

                  Row(
                    children: [
                      const Icon(Icons.email_outlined, size: 16, color: Colors.black45),
                      const SizedBox(width: 6),
                      Expanded(child: Text(email, style: GoogleFonts.inter(fontSize: 12))),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.phone_outlined, size: 16, color: Colors.black45),
                      const SizedBox(width: 6),
                      Text(phone, style: GoogleFonts.inter(fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),

            // petit badge (optionnel)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(.18),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'INS-${teacher.id.toString().padLeft(3, '0')}',
                style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
