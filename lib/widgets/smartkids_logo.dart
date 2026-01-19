import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SmartKidsLogo extends StatelessWidget {
  const SmartKidsLogo({
    super.key,
    this.fontSize = 22,
    this.letterSpacing = 1.2,
  });

  final double fontSize;
  final double letterSpacing;

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.ribeye(
      fontSize: fontSize,
      fontWeight: FontWeight.w400, // Ribeye Regular
      letterSpacing: letterSpacing,
      height: 1,
    );

    // Couleurs (tu peux ajuster pour matcher exactement ton image)
    const colors = <Color>[
      Color(0xFFE56A73), // S
      Color(0xFF89C2B0), // M
      Color(0xFFF2D35E), // A
      Color(0xFF8BB0D6), // R
      Color(0xFF8E89C8), // T
      Color(0xFFE56A73), // (espace -> on ignore)
      Color(0xFF89C2B0), // K
      Color(0xFFF2D35E), // I
      Color(0xFF8BB0D6), // D
      Color(0xFFE56A73), // S
    ];

    const text = 'SMART KIDS';

    int colorIndex = 0;

    return RichText(
      text: TextSpan(
        children: text.split('').map((ch) {
          if (ch == ' ') {
            return TextSpan(text: ' ', style: style.copyWith(color: Colors.transparent));
          }
          final c = colors[colorIndex.clamp(0, colors.length - 1)];
          colorIndex++;
          return TextSpan(text: ch, style: style.copyWith(color: c));
        }).toList(),
      ),
      maxLines: 1,
      overflow: TextOverflow.visible,
    );
  }
}
