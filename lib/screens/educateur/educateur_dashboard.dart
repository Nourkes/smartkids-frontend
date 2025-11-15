import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'educateur_grades_page.dart';
import 'educateur_emploi_annee_page.dart';
import 'presence_mark_page.dart';
import 'educateur_daily_schedule_page.dart';

import '../../models/classe.dart';
import '../../services/presence_api.dart';
import '../../services/auth_service.dart';
import 'package:google_fonts/google_fonts.dart';

/// ===========================================================================
/// 1) Écran d’ouverture : Emploi du jour (sans shell)
/// ===========================================================================
class EducateurDashboard extends StatelessWidget {
  const EducateurDashboard({super.key});
  static const route = '/educateur/dashboard';

  @override
  Widget build(BuildContext context) {
    // On retourne directement la page qui possède déjà son Scaffold + AppBar + Drawer
    return const EducateurDailySchedulePage();
  }
}


/// ===========================================================================
/// 2) EduShell : AppBar (menu à droite) + Drawer latéral (bg #A19AD3)
/// ===========================================================================
class EduShell extends StatefulWidget {
  const EduShell({
    super.key,
    required this.title,
    required this.body,
    this.actions,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;

  @override
  State<EduShell> createState() => _EduShellState();
}

class _EduShellState extends State<EduShell> {
  // Couleur du drawer (mise à jour) + style texte (Blanc, Poppins Medium 15)
  static const Color _drawerBg = Color(0xFFA19AD3);
  final TextStyle _drawerLabelStyle =
  GoogleFonts.poppins(fontWeight: FontWeight.w500, fontSize: 15, color: Colors.white);

  final _presenceApi = PresenceApi();

  void _openDrawer(BuildContext ctx) => Scaffold.of(ctx).openDrawer();
  void _closeDrawer() => Navigator.pop(context);

  /// ------------------- NAV: ouvre cibles -------------------
  void _navEmploi() {
    _closeDrawer();
    Navigator.pushReplacementNamed(context, EducateurDailySchedulePage.route);
  }

  Future<void> _navClasses() async {
    _closeDrawer();
    final classes = await _presenceApi.mesClasses();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      builder: (_) => _ClassesSheet(classes: classes),
    );
  }

  void _navPlanning() {
    _closeDrawer();
    Navigator.pushReplacementNamed(context, EducateurEmploiAnneePage.route);
  }

  void _navStats() {
    _closeDrawer();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Statistiques : à venir')),
    );
  }

  void _navNotes() {
    _closeDrawer();
    Navigator.pushReplacementNamed(context, EducateurGradesPage.route);
  }

  void _navAbsences() {
    _closeDrawer();
    Navigator.pushReplacementNamed(context, PresenceMarkPage.route);
  }

  void _navAccount() {
    _closeDrawer();
    // TODO: Navigator.pushNamed(context, '/account');
  }

  void _navSettings() {
    _closeDrawer();
    // TODO: Navigator.pushNamed(context, '/settings');
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Se déconnecter')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await context.read<AuthService>().logout();
      } catch (_) {}
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userName = context.watch<AuthService>().currentUser?.name ?? 'Éducateur·trice';

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),

      // ===== Drawer latéral (fond #A19AD3)
      drawerEdgeDragWidth: 36,
      drawer: Drawer(
        width: MediaQuery.of(context).size.width * 0.82,
        backgroundColor: _drawerBg,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(topRight: Radius.circular(16), bottomRight: Radius.circular(16)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.white.withOpacity(.3),
                      child: const Icon(Icons.person, color: Colors.white),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Hello,',
                              style: GoogleFonts.poppins(
                                  color: Colors.white.withOpacity(.95),
                                  fontWeight: FontWeight.w500,
                                  fontSize: 15)),
                          Text(
                            userName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(onPressed: _closeDrawer, icon: const Icon(Icons.close, color: Colors.white)),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(color: Colors.white.withOpacity(.55), height: 28),

                // Menu (sans "pets") – libellés en blanc Poppins Medium 15
                _drawerItem(Icons.today_outlined,        'Emploi du jour',        _navEmploi),
                _drawerItem(Icons.class_outlined,        'Mes classes',           _navClasses),
                _drawerItem(Icons.event_note_outlined,   'Planning',              _navPlanning),
                _drawerItem(Icons.bar_chart_outlined,    'Mes stats',             _navStats),
                _drawerItem(Icons.grade_outlined,        'Saisie des notes',      _navNotes),
                _drawerItem(Icons.check_circle_outlined, 'Marquer les absences',  _navAbsences),

                Divider(color: Colors.white.withOpacity(.55), height: 28),
                _drawerItem(Icons.account_circle_outlined, 'Account',  _navAccount),
                _drawerItem(Icons.settings_outlined,        'Settings', _navSettings),

                const Spacer(),
                TextButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout, color: Colors.white),
                  label: Text(
                    'Sign out',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // ===== AppBar (menu à DROITE)
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          ...(widget.actions ?? const []),
          Builder(
            builder: (ctx) => IconButton(
              tooltip: 'Menu',
              icon: const Icon(Icons.menu),
              onPressed: () => _openDrawer(ctx),
            ),
          ),
        ],
      ),

      // ===== Contenu
      body: widget.body,
    );
  }

  Widget _drawerItem(IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Colors.white),
      title: Text(label, style: _drawerLabelStyle),
      onTap: onTap,
      minLeadingWidth: 28,
      visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
    );
  }
}

/// ===========================================================================
/// 3) Bottom sheet "Mes classes" (réutilisé par le shell)
/// ===========================================================================
class _ClassesSheet extends StatelessWidget {
  const _ClassesSheet({required this.classes});
  final List<Classe> classes;

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFA19AD3);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(height: 12),
            Text('Mes classes',
                style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: classes.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final c = classes[i];
                  return ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: accent,
                      child: Icon(Icons.class_, color: Colors.white),
                    ),
                    title: Text(c.nom ?? 'Classe ${c.id}', style: GoogleFonts.poppins()),
                    subtitle: Text('Niveau: ${c.niveau}', style: GoogleFonts.poppins(fontSize: 13)),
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
