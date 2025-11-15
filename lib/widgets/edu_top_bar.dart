// lib/widgets/edu_top_bar.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class EduTopBar extends StatelessWidget implements PreferredSizeWidget {
  const EduTopBar({
    super.key,
    required this.title,
    this.onMenuPressed,          // si tu veux overrider l'action du menu
    this.showBack = false,       // affiche un bouton retour à gauche si besoin
    this.backgroundColor = Colors.white,
  });

  final String title;
  final VoidCallback? onMenuPressed;
  final bool showBack;
  final Color backgroundColor;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: backgroundColor,
      foregroundColor: Colors.black87,
      elevation: 0.5,
      centerTitle: true,
      // Bouton retour optionnel (sinon rien à gauche)
      leading: showBack ? const BackButton() : const SizedBox.shrink(),
      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w600,
          fontSize: 16,
          color: const Color(0xFF333333),
        ),
      ),
      actions: [
        // Builder pour accéder au Scaffold.of(context).openDrawer()
        Builder(
          builder: (ctx) => IconButton(
            tooltip: 'Menu',
            icon: const Icon(Icons.menu_rounded),
            onPressed: onMenuPressed ?? () {
              // ouvre le Drawer du Scaffold courant s’il existe
              final scaffoldState = Scaffold.maybeOf(ctx);
              if (scaffoldState?.hasDrawer ?? false) {
                scaffoldState!.openDrawer();
              }
            },
          ),
        ),
      ],
    );
  }
}
