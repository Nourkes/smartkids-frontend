import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../screens/educateur/educateur_daily_schedule_page.dart';
import '../screens/educateur/presence_mark_page.dart';
import '../screens/educateur/educateur_emploi_annee_page.dart';
import '../screens/educateur/educateur_grades_page.dart';
import '../services/auth_service.dart';

// 👇 ajoute l'import Chat
import '../screens/chat/chat_rooms_page.dart';
import '../theme/app_colors.dart';

class EduSideDrawer extends StatelessWidget {
  const EduSideDrawer({super.key, this.userName});

  final String? userName;

  static const _bg = Color(0xFFA19AD3); // violet demandé
  static const _txt = Colors.white;

  TextStyle get _itemStyle => GoogleFonts.poppins(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: _txt,
  );

  @override
  Widget build(BuildContext context) {
    final name = userName ??
        (context.read<AuthService>().currentUser?.name ?? 'Éducateur·trice');

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.82,
      backgroundColor: _bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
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
                  const CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.white70,
                    child: Icon(Icons.person, color: Color(0xFF333333)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Hello, $name',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        color: _txt,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: _txt),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(color: _txt.withOpacity(.35), height: 24),

              _item(context, Icons.today_outlined, 'Emploi du jour', () {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(
                    context, EducateurDailySchedulePage.route);
              }),

              _item(context, Icons.chat_bubble_outline, 'Messagerie', () {
                Navigator.pop(context);
                // ouvre la page des salons de discussion
                Navigator.pushReplacementNamed(context, ChatRoomsPage.route);
              }),

              _item(context, Icons.check_circle_outlined, 'Marquer les absences', () {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(context, PresenceMarkPage.route);
              }),

              _item(context, Icons.class_outlined, 'Mes classes', () {
                Navigator.pop(context);
                // si tu as une bottom-sheet à ouvrir, fais-le ici
              }),

              _item(context, Icons.event_note_outlined, 'Emploi Annuel', () {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(context, EducateurEmploiAnneePage.route);
              }),

              _item(context, Icons.bar_chart_outlined, 'Mes stats', () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Statistiques : à venir')),
                );
              }),

              _item(context, Icons.grade_outlined, 'Saisie des notes', () {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(context, EducateurGradesPage.route);
              }),

              Divider(color: _txt.withOpacity(.35), height: 28),

              _item(context, Icons.account_circle_outlined, 'Account', () {
                Navigator.pop(context);
              }),

              _item(context, Icons.settings_outlined, 'Settings', () {
                Navigator.pop(context);
              }),

              const Spacer(),

              TextButton.icon(
                onPressed: () async {
                  try {
                    await context.read<AuthService>().logout();
                  } catch (_) {}
                  if (context.mounted) {
                    Navigator.pop(context);
                    Navigator.pushNamedAndRemoveUntil(
                        context, '/login', (_) => false);
                  }
                },
                icon: const Icon(Icons.logout, color: AppColors.yellow),
                label:Text(
                  'Sign out',
                  style: _itemStyle.copyWith(
                    color: AppColors.yellow,
                  ),
                )

              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      minLeadingWidth: 28,
      leading: Icon(icon, color: _txt),
      title: Text(label, style: _itemStyle),
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
    );
  }
}
