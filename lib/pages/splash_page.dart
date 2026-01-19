import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 🎠 Zone animation circulaire
            SizedBox(
              width: 220,
              height: 220,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (_, __) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      // 🧸 Logo central
                      Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          color: AppColors.lavender,
                          shape: BoxShape.circle,
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.shadow,
                              blurRadius: 20,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.child_friendly,
                          color: Colors.white,
                          size: 60,
                        ),
                      ),

                      // 👧👦 Enfants en cercle
                      _kidDot(angle: 0),
                      _kidDot(angle: pi / 2),
                      _kidDot(angle: pi),
                      _kidDot(angle: 3 * pi / 2),
                    ],
                  );
                },
              ),
            ),

            const SizedBox(height: 30),

            const Text(
              'SmartKids',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.lavender,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Un jardin d’enfants joyeux et sécurisé',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textMuted,
              ),
            ),

            const SizedBox(height: 40),

            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation(AppColors.mint),
            ),
          ],
        ),
      ),
    );
  }

  /// 🎨 Petit enfant (point coloré) qui tourne
  Widget _kidDot({required double angle}) {
    final radius = 90.0;
    final rotation = _controller.value * 2 * pi;

    return Transform.translate(
      offset: Offset(
        cos(angle + rotation) * radius,
        sin(angle + rotation) * radius,
      ),
      child: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: _kidColor(angle),
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Color _kidColor(double angle) {
    if (angle == 0) return AppColors.pink;
    if (angle == pi / 2) return AppColors.yellow;
    if (angle == pi) return AppColors.mint;
    return AppColors.lavender;
  }
}
