// lib/screens/parent/parent_dashboard.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/auth_service.dart';
import '../activites_page.dart';                // <— AJOUT
import 'parent_child_picker_page.dart';
import 'parent_attendance_page.dart';
import 'parent_menu_week_page.dart';
import 'parent_report_card_page.dart';
import 'parent_profile_page.dart';
import '../chat/chat_rooms_page.dart';

class ParentDashboard extends StatefulWidget {
  const ParentDashboard({super.key});
  static const route = '/parent/dashboard';

  @override
  State<ParentDashboard> createState() => _ParentDashboardState();
}

class _ParentDashboardState extends State<ParentDashboard> {
  bool _pushed = false;
  bool _loggingOut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _pushed) return;
      _pushed = true;
      // Navigator.of(context).pushNamed(ParentChildPickerPage.route);
    });
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    try {
      await context.read<AuthService>().logout();
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/login', (r) => false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Déconnexion impossible : $e')),
      );
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const cPurple = Color(0xFFA19AD3);
    const cGreen  = Color(0xFFA1D6CB);
    const cRed    = Color(0xFFFFC8C8);
    const cBlue   = Color(0xFFB8D5FF);
    const cMint   = Color(0xFFD6F2E7);
    const cYellow66 = Color(0xA8FFF574); // ≈ 66% d’opacité SANS appel de méthode

    return Scaffold(
      appBar: AppBar(
        title: const Text('Espace Parent'),
        actions: [
          IconButton(
            tooltip: 'Se déconnecter',
            onPressed: _loggingOut ? null : _logout,
            icon: _loggingOut
                ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Text('Bienvenue 👋',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('Accédez rapidement aux informations de vos enfants.',
              style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 18),

          // ---- Grille de tuiles ----
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: const [
              _DashTile(
                color: cPurple,
                icon: Icons.schedule,
                title: 'Emploi du temps',
                subtitle: 'Cours du jour',
                routeName: ParentChildPickerPage.route,
              ),
              _DashTile(
                color: cBlue,
                icon: Icons.event_available,
                title: 'Présences',
                subtitle: 'Calendrier & stats',
                routeName: ParentAttendancePage.route,
              ),
              _DashTile(
                color: cGreen,
                icon: Icons.restaurant_menu,
                title: 'Repas de la semaine',
                subtitle: 'Menu cantine',
                routeName: ParentMenuWeekPage.route,
              ),
              _DashTile(
                color: cRed,
                icon: Icons.article,
                title: 'Bulletin',
                subtitle: 'Par semestre',
                routeName: ParentReportCardPage.route,
              ),
              _DashTile(
                color: cMint,
                icon: Icons.person,
                title: 'Profil',
                subtitle: 'Infos & contacts',
                routeName: ParentProfilePage.route,
              ),
              _DashTile(
                color: Color(0xFF8BC34A),
                icon: Icons.forum_outlined,
                title: 'Messagerie',
                subtitle: 'Salons de classe',
                routeName: ChatRoomsPage.route,
              ),
              _DashTile( // <— Tuile Activités
                color: cYellow66,
                icon: Icons.event_note_outlined,
                title: 'Activités',
                subtitle: 'Événements & ateliers',
                routeName: ActivitesPage.route,
              ),
            ],
          ),
          const SizedBox(height: 24),

          ElevatedButton.icon(
            icon: const Icon(Icons.calendar_today),
            label: const Text('Voir le planning'),
            onPressed: () => Navigator.of(context).pushNamed(
              ParentChildPickerPage.route,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashTile extends StatelessWidget {
  const _DashTile({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.routeName,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final String routeName;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final tileW = (w - 16 - 16 - 12) / 2;

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => Navigator.of(context).pushNamed(routeName),
      child: Container(
        width: tileW,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          // remplace withOpacity() déprécié :
          color: color.withValues(alpha: .22),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color.withValues(alpha: .55), width: 1),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 12,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: Colors.white,
              child: Icon(icon, color: Colors.black87),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}
