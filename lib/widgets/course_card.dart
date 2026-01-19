// lib/widgets/course_card.dart
import 'package:flutter/material.dart';
import '../theme/app_colors.dart'; // ← Ajouter cet import

class CourseCard extends StatelessWidget {
  const CourseCard({
    super.key,
    required this.borderColor,
    required this.timeRange,
    required this.room,
    required this.title,
    required this.teacher,
    this.icon = Icons.inventory_2_outlined,
  });

  final Color borderColor;
  final String timeRange;
  final String room;
  final String title;
  final String teacher;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, c) {
      // ✅ plus petit + responsive
      final s = (c.maxWidth / 430).clamp(0.80, 0.95);

      final pad = 12.0 * s;
      final r = 18.0 * s;
      final iconBox = 42.0 * s;

      return Container(
        margin: EdgeInsets.only(bottom: 10 * s),
        padding: EdgeInsets.all(pad),
        decoration: BoxDecoration(
          color: AppColors.pageBg,
          borderRadius: BorderRadius.circular(r),
          border: Border.all(color: borderColor, width: 1.6 * s),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000), // ← Réduire l'ombre (de 0x14 à 0x08)
              blurRadius: 8, // ← Réduire le flou (de 14 à 8)
              offset: Offset(0, 2), // ← Réduire l'offset (de 6 à 2)
            ),
          ],
        ),

        // ✅ pas de height fixe => plus d’overflow
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: iconBox,
              height: iconBox,
              decoration: BoxDecoration(
                color: borderColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14 * s),
              ),
              child: Icon(icon, size: 20 * s, color: borderColor),
            ),
            SizedBox(width: 12 * s),

            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min, // ✅ important
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          timeRange,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13 * s,
                            fontWeight: FontWeight.w700,
                            color: Colors.black54,
                            height: 1.0,
                          ),
                        ),
                      ),
                      SizedBox(width: 10 * s),
                      Text(
                        room,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13 * s,
                          fontWeight: FontWeight.w700,
                          color: Colors.black54,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 6 * s),

                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 20 * s,
                      fontWeight: FontWeight.w900,
                      color: Colors.black87,
                      height: 1.05,
                    ),
                  ),

                  SizedBox(height: 4 * s),

                  Text(
                    teacher,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13 * s,
                      fontWeight: FontWeight.w700,
                      color: Colors.black45,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}
