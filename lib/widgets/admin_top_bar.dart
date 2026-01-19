import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AdminTopBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onBack;

  const AdminTopBar({
    super.key,
    required this.title,
    this.onBack,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,

      // 🔙 Chevron gauche
      leading: IconButton(
        icon: const Icon(
          Icons.chevron_left_rounded,
          size: 32,
        ),
        color: AppColors.pink,
        onPressed: onBack ?? () => Navigator.of(context).maybePop(),
      ),

      // 📝 Titre
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.pink,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
      ),

      // 🎨 petite ligne en bas (signature visuelle)
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: AppColors.pink.withOpacity(0.25),
        ),
      ),
    );
  }
}
