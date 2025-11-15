// lib/utils/auth_guard.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../screens/login_screen.dart';

/// Widget qui protège les routes selon le rôle utilisateur
class AuthGuard extends StatelessWidget {
  final Widget child;
  final List<String> allowedRoles; // ['admin'], ['educateur'], ['parent'], ou plusieurs
  final String? redirectRoute;

  const AuthGuard({
    super.key,
    required this.child,
    required this.allowedRoles,
    this.redirectRoute,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, _) {
        // Pas connecté -> redirect vers login
        if (!authService.isAuthenticated) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.of(context).pushReplacementNamed('/login');
          });
          return const SizedBox.shrink();
        }

        final userRole = authService.currentUser?.role;

        // Rôle autorisé -> afficher le contenu
        if (userRole != null && allowedRoles.contains(userRole)) {
          return child;
        }

        // Rôle non autorisé -> afficher page d'erreur ou rediriger
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (redirectRoute != null) {
            Navigator.of(context).pushReplacementNamed(redirectRoute!);
          } else {
            Navigator.of(context).pushReplacementNamed(authService.homeRoute);
          }
        });

        return const _UnauthorizedPage();
      },
    );
  }
}

/// Page affichée quand l'utilisateur n'a pas les permissions
class _UnauthorizedPage extends StatelessWidget {
  const _UnauthorizedPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Accès refusé')),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Vous n\'avez pas accès à cette page',
              style: TextStyle(fontSize: 18),
            ),
            SizedBox(height: 8),
            Text(
              'Contactez votre administrateur si nécessaire',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

/// Extension pour simplifier l'utilisation des guards
extension AuthGuardExtension on Widget {
  Widget requireAuth(List<String> allowedRoles) {
    return AuthGuard(
      allowedRoles: allowedRoles,
      child: this,
    );
  }

  Widget requireAdmin() => requireAuth(['admin']);
  Widget requireEducateur() => requireAuth(['educateur']);
  Widget requireParent() => requireAuth(['parent']);
  Widget requireAdminOrEducateur() => requireAuth(['admin', 'educateur']);
}