import 'package:flutter/material.dart';
import '../models/child_min.dart';
import '../theme/app_colors.dart';

Future<ChildMin?> showChildPickerBottomSheet({
  required BuildContext context,
  required List<ChildMin> children,
  int? selectedId,
}) {
  final palette = [
    AppColors.lavender,
    AppColors.mint,
    AppColors.yellow,
    AppColors.pink,
  ];

  return showModalBottomSheet<ChildMin>(
    context: context,
    backgroundColor: Colors.white,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Choisir un enfant',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),

              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: children.length,
                  itemBuilder: (_, i) {
                    final c = children[i];
                    final isSelected =
                        c.id != null && c.id == selectedId;

                    // ✅ couleur différente par enfant
                    final avatarColor = palette[i % palette.length];

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        dense: true,
                        contentPadding:
                        const EdgeInsets.symmetric(horizontal: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),

                        // ✅ AVATAR COLORÉ + ICÔNE VISIBLE
                        leading: CircleAvatar(
                          radius: 20,
                          backgroundColor: avatarColor,
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Image.asset(
                              'assets/icons/enfant.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),

                        title: Text(
                          (c.name ?? 'Enfant ${c.id}').trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),

                        subtitle: Text(
                          c.classeName?.isNotEmpty == true
                              ? 'Classe : ${c.classeName}'
                              : (c.classeId == null
                              ? 'Pas de classe'
                              : 'Classe #${c.classeId}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                          ),
                        ),

                        trailing: isSelected
                            ? Icon(
                          Icons.check_circle_rounded,
                          color: avatarColor, // ✅ même couleur que l’avatar
                        )
                            : Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16,
                          color: avatarColor.withOpacity(0.6), // ✅ même palette, plus doux
                        ),


                        onTap: () => Navigator.pop(ctx, c),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
