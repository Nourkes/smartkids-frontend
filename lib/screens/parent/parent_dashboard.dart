// lib/screens/parent/parent_dashboard.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:smartkids_clean/screens/parent/parent_emploi_annee_page.dart';

import '../../services/auth_service.dart';
import '../../state/selected_child_store.dart';
import '../../widgets/smartkids_logo.dart';

import '../activites_page.dart';
import '../chat/chat_rooms_page.dart';

import 'parent_attendance_page.dart';
import 'parent_menu_week_page.dart';
import 'parent_report_card_page.dart';
import 'parent_profile_page.dart';
import 'parent_schedule_page.dart';

const String baseUrl = 'http://10.0.2.2:8000';

class ParentDashboard extends StatefulWidget {
  const ParentDashboard({super.key});
  static const route = '/parent/dashboard';

  @override
  State<ParentDashboard> createState() => _ParentDashboardState();
}

class _ParentDashboardState extends State<ParentDashboard> {
  bool _loggingOut = false;
  bool _checkingEnrollment = true;

  List<SelectedChild>? _cachedChildren;

  @override
  void initState() {
    super.initState();
    _checkEnrollmentStatus();
  }

  Future<void> _checkEnrollmentStatus() async {
    try {
      final authService = context.read<AuthService>();
      final token = authService.token;

      if (token == null || token.isEmpty) {
        if (!mounted) return;
        setState(() => _checkingEnrollment = false);
        return;
      }

      final response = await http.get(
        Uri.parse('$baseUrl/api/parent/enrollment-status'),
        headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
      );

      if (!mounted) return;
      setState(() => _checkingEnrollment = false);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['has_any_active'] == false) _showReenrollmentDialog();
      } else if (response.statusCode == 403) {
        _showReenrollmentDialog();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _checkingEnrollment = false);
    }
  }

  void _showReenrollmentDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
            SizedBox(width: 12),
            Text('Réinscription requise'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aucun enfant inscrit pour l\'année scolaire en cours.',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
            SizedBox(height: 12),
            Text(
              'Veuillez procéder à une nouvelle inscription pour accéder à l\'application.',
              style: TextStyle(fontSize: 14, color: Colors.black87),
            ),
          ],
        ),
        actions: [
          TextButton(
            child: const Text('Se déconnecter'),
            onPressed: () async {
              Navigator.of(context).pop();
              await _logout();
            },
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.edit_note),
            label: const Text('Nouvelle inscription'),
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.pushReplacementNamed(context, '/formulaire-inscription');
            },
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    try {
      await context.read<AuthService>().logout();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (r) => false);
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  /* ===================== AUTO-SELECT CHILD (for pages that need it) ===================== */

  Future<List<SelectedChild>> _fetchChildren() async {
    final auth = context.read<AuthService>();
    final token = auth.token ?? '';

    // ✅ CORRECT endpoint from your routes/api.php
    final resp = await http.get(
      Uri.parse('$baseUrl/api/parent/enfants'),
      headers: {'Authorization': 'Bearer $token', 'Accept': 'application/json'},
    );

    if (resp.statusCode != 200) {
      throw Exception('Impossible de récupérer les enfants (HTTP ${resp.statusCode})');
    }

    final decoded = json.decode(resp.body);

    final rawList = (decoded is Map && decoded['data'] is List)
        ? decoded['data'] as List
        : (decoded is List ? decoded : <dynamic>[]);

    final kids = rawList.map((e) {
      final m = (e as Map).cast<String, dynamic>();
      final id = (m['id'] ?? 0) as int;

      final prenom = (m['prenom'] ?? m['first_name'] ?? '').toString();
      final nom = (m['nom'] ?? m['last_name'] ?? '').toString();

      final label = (m['nom_complet'] ??
          m['full_name'] ??
          m['label'] ??
          ('$prenom $nom').trim())
          .toString();

      return SelectedChild(
        id: id,
        label: label.isEmpty ? 'Enfant #$id' : label,
      );
    }).where((c) => c.id != 0).toList();

    if (kids.isEmpty) throw Exception('Aucun enfant trouvé pour ce parent.');
    return kids;
  }

  Future<SelectedChild> _ensureSelectedChild() async {
    final store = context.read<SelectedChildStore>();

    if (store.current != null) return store.current!;
    if (_cachedChildren != null && _cachedChildren!.isNotEmpty) {
      final first = _cachedChildren!.first;
      await store.set(first);
      return first;
    }

    final kids = await _fetchChildren();
    _cachedChildren = kids;
    final first = kids.first;
    await store.set(first);
    return first;
  }

  Future<void> _openRoute(String route, {required bool needsChild}) async {
    try {
      if (needsChild) {
        await _ensureSelectedChild();
      }
      if (!mounted) return;
      Navigator.of(context).pushNamed(route);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingEnrollment) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(child: _CuteLoader()),
      );
    }

    final tiles = <_TileData>[
      // ✅ Emploi du temps : open schedule page (no child picker screen)
      const _TileData(
        title: 'Emploi du temps',
        routeName: ParentEmploiAnneePage.route, // ✅ annuel
        imagePath: 'assets/illustrations/timetable.png',
        needsChild: true,
      ),

      const _TileData(
        title: 'Présences',
        routeName: ParentAttendancePage.route,
        imagePath: 'assets/illustrations/attendance.png',
        needsChild: true,
      ),
      const _TileData(
        title: 'Menu cantine',
        routeName: ParentMenuWeekPage.route,
        imagePath: 'assets/illustrations/meals.png',
        needsChild: true,
      ),
      const _TileData(
        title: 'Bulletin',
        routeName: ParentReportCardPage.route,
        imagePath: 'assets/illustrations/report.png',
        needsChild: true,
      ),
      const _TileData(
        title: 'Profil',
        routeName: ParentProfilePage.route,
        imagePath: 'assets/illustrations/profile.png',
        needsChild: false,
      ),
      const _TileData(
        title: 'Messagerie',
        routeName: ChatRoomsPage.route,
        imagePath: 'assets/illustrations/chat.png',
        needsChild: false,
      ),
      const _TileData(
        title: 'Activités',
        routeName: ActivitesPage.route,
        imagePath: 'assets/illustrations/activities.png',
        needsChild: false,
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        toolbarHeight: 54,
        titleSpacing: 12,
        title: const SmartKidsLogo(fontSize: 22),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            onPressed: _loggingOut ? null : _logout,
            icon: _loggingOut
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.logout_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
          children: [
            const _HeroHeader(), // ✅ pas de stroke ici
            const SizedBox(height: 14),

            LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                const gap = 12.0;
                final cardW = (w - gap) / 2;
                final cardH = (cardW * 0.82).clamp(150.0, 175.0);

                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final t in tiles)
                      _DashCardKidNoLogo(
                        width: cardW,
                        height: cardH,
                        title: t.title,
                        imagePath: t.imagePath,
                        onTap: () => unawaited(_openRoute(t.routeName, needsChild: t.needsChild)),
                      ),
                  ],
                );
              },
            ),

            const SizedBox(height: 18),

            // ✅ Planning du Jour => même page que emploi
            _PlanningBoxCTA(
              label: 'Planning du Jour',
              onTap: () => unawaited(_openRoute(ParentSchedulePage.route, needsChild: true)),
            ),
          ],
        ),
      ),
    );
  }
}

/* ===================== HEADER (sans stroke) ===================== */

class _HeroHeader extends StatelessWidget {
  const _HeroHeader();

  @override
  Widget build(BuildContext context) {
    const pink = Color(0xFFFF7F7F);

    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final titleSize = (w * 0.070).clamp(20.0, 28.0);
        final subSize = (w * 0.045).clamp(13.0, 18.0);
        final imgW = (w * 0.44).clamp(140.0, 185.0);
        final imgH = (imgW * 0.60).clamp(78.0, 100.0);

        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            constraints: const BoxConstraints(minHeight: 150),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
            decoration: BoxDecoration(
              color: pink.withOpacity(0.54),
              borderRadius: BorderRadius.circular(8),
              // ✅ pas de Border.all => pas de stroke
            ),
            child: Stack(
              children: [
                Positioned(
                  top: -40,
                  left: -40,
                  child: Container(
                    width: w * 0.60,
                    height: w * 0.60,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.10),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bienvenue!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: titleSize,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'La journée de votre enfant commence ici ✨',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: subSize,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withOpacity(0.95),
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/illustrations/welcome.png',
                        width: imgW,
                        height: imgH,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/* ===================== CARD ===================== */

class _DashCardKidNoLogo extends StatelessWidget {
  const _DashCardKidNoLogo({
    required this.width,
    required this.height,
    required this.title,
    required this.onTap,
    required this.imagePath,
  });

  final double width;
  final double height;
  final String title;
  final VoidCallback onTap;
  final String imagePath;

  @override
  Widget build(BuildContext context) {
    const borderColor = Color(0xFFFF6B6B);

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor, width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(child: Center(child: Image.asset(imagePath, fit: BoxFit.contain))),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

/* ===================== CTA ===================== */

class _PlanningBoxCTA extends StatelessWidget {
  const _PlanningBoxCTA({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const borderColor = Color(0xFFFF6B6B);

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: borderColor.withOpacity(0.45),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor, width: 2),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Colors.white),
        ),
      ),
    );
  }
}

/* ===================== LOADER ===================== */

class _CuteLoader extends StatelessWidget {
  const _CuteLoader();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0x0F000000)),
          boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 18, offset: Offset(0, 10))],
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('On prépare votre espace… 🧸', style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

class _TileData {
  const _TileData({
    required this.title,
    required this.routeName,
    required this.imagePath,
    required this.needsChild,
  });

  final String title;
  final String routeName;
  final String imagePath;
  final bool needsChild;
}
