import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:characters/characters.dart';
import 'package:provider/provider.dart';

import 'package:smartkids_clean/theme/app_colors.dart';
import 'package:smartkids_clean/services/auth_service.dart';
import 'package:smartkids_clean/screens/admin/admin_dashboard.dart';
import 'package:smartkids_clean/screens/educateur/educateur_dashboard.dart';
import 'package:smartkids_clean/screens/parent/parent_dashboard.dart';
import 'package:smartkids_clean/screens/auth/change_pwd_screens.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController(text: 'contact@dscodetech.com');
  final _pwdCtrl = TextEditingController();
  bool _obscure = true;

  TextStyle get _labelStyle => GoogleFonts.poppins(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: AppColors.textMuted,
  );

  InputDecoration _fieldDecoration(String hint, {Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.fieldFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.fieldBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.fieldBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.lavender, width: 1.4),
      ),
      suffixIcon: suffix,
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final authService = Provider.of<AuthService>(context, listen: false);

    final result = await authService.login(
      _emailCtrl.text.trim(),
      _pwdCtrl.text,
    );

    if (!mounted) return;

    if (result.success) {
      final user = authService.currentUser;

      final mustChange =
          result.forcePasswordChange || (user?.mustChangePassword ?? false);

      if (mustChange) {
        Navigator.of(context)
            .pushReplacementNamed(ChangePwdMethodScreen.route);
        return;
      }

      _redirectBasedOnRole(authService);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error ?? 'Erreur de connexion'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _redirectBasedOnRole(AuthService authService) {
    final user = authService.currentUser;
    if (user == null) return;

    String route;
    switch (user.role) {
      case 'admin':
        route = AdminDashboard.route;
        break;
      case 'educateur':
        route = EducateurDashboard.route;
        break;
      case 'parent':
        route = ParentDashboard.route;
        break;
      default:
        route = '/smartkids_home';
    }

    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: Consumer<AuthService>(
        builder: (context, authService, _) {
          return LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                child: ConstrainedBox(
                  constraints:
                  BoxConstraints(minHeight: constraints.maxHeight),
                  child: SizedBox(
                    width: double.infinity,
                    height: constraints.maxHeight,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: const [
                          BoxShadow(
                            blurRadius: 18,
                            spreadRadius: -6,
                            offset: Offset(0, 12),
                            color: AppColors.shadow,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding:
                        const EdgeInsets.fromLTRB(22, 28, 22, 18),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _SmartKidsTitle(),
                            const SizedBox(height: 26),

                            // ===== FORM =====
                            Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.stretch,
                                children: [
                                  Text('Your Email', style: _labelStyle),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _emailCtrl,
                                    keyboardType:
                                    TextInputType.emailAddress,
                                    textInputAction:
                                    TextInputAction.next,
                                    enabled: !authService.isLoading,
                                    decoration: _fieldDecoration(
                                        'contact@dscodetech.com'),
                                    validator: (v) {
                                      final s = (v ?? '').trim();
                                      if (s.isEmpty) return 'Email required';
                                      final rx = RegExp(
                                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                                      if (!rx.hasMatch(s)) {
                                        return 'Invalid email';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  Text('Password', style: _labelStyle),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _pwdCtrl,
                                    obscureText: _obscure,
                                    enabled: !authService.isLoading,
                                    textInputAction:
                                    TextInputAction.done,
                                    decoration: _fieldDecoration('••••••••')
                                        .copyWith(
                                      suffixIcon: IconButton(
                                        icon: Icon(_obscure
                                            ? Icons.visibility_off
                                            : Icons.visibility),
                                        onPressed: () => setState(
                                                () => _obscure = !_obscure),
                                      ),
                                    ),
                                    validator: (v) =>
                                    (v ?? '').length < 6
                                        ? 'Min 6 characters'
                                        : null,
                                    onFieldSubmitted: (_) => _submit(),
                                  ),
                                ],
                              ),
                            ),

                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: authService.isLoading ? null : () {},
                                child:
                                const Text('Forgot password?'),
                              ),
                            ),

                            const SizedBox(height: 6),

                            SizedBox(
                              height: 48,
                              child: FilledButton(
                                onPressed: authService.isLoading
                                    ? null
                                    : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor:
                                  AppColors.lavender,
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(12),
                                  ),
                                ),
                                child: authService.isLoading
                                    ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child:
                                  CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor:
                                    AlwaysStoppedAnimation<
                                        Color>(Colors.white),
                                  ),
                                )
                                    : const Text('Continue'),
                              ),
                            ),

                            const SizedBox(height: 22),
                            const _OrDivider(),
                            const SizedBox(height: 16),

                            SizedBox(
                              height: 48,
                              child: OutlinedButton.icon(
                                onPressed:
                                authService.isLoading ? null : () {},
                                icon: const _GoogleG(size: 20),
                                label:
                                const Text('Login with Google'),
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 18),

                            Center(
                              child: Wrap(
                                crossAxisAlignment:
                                WrapCrossAlignment.center,
                                children: [
                                  const Text(
                                      "Don't have an account? "),
                                  GestureDetector(
                                    onTap: authService.isLoading
                                        ? null
                                        : () {},
                                    child: Text(
                                      'Sign up',
                                      style: GoogleFonts.poppins(
                                        fontWeight:
                                        FontWeight.w600,
                                        color:
                                        AppColors.lavender,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            Center(
                              child: Image.asset(
                                'assets/illustrations/smartkids.png',
                                height: 140,
                                fit: BoxFit.contain,
                                errorBuilder:
                                    (_, __, ___) =>
                                const SizedBox.shrink(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// =====================
// Widgets inchangés
// =====================

class _SmartKidsTitle extends StatelessWidget {
  const _SmartKidsTitle();

  static const List<Color> _palette = <Color>[
    AppColors.lavender,
    AppColors.mint,
    AppColors.yellow,
    AppColors.pink,
  ];

  @override
  Widget build(BuildContext context) {
    const text = 'SMART KIDS';
    final spans = <TextSpan>[];
    var i = 0;

    for (final ch in text.characters) {
      if (ch == ' ') {
        spans.add(const TextSpan(text: ' '));
      } else {
        spans.add(
          TextSpan(
            text: ch,
            style: GoogleFonts.ribeye(
              fontSize: 40,
              color: _palette[i % _palette.length],
              letterSpacing: 2,
            ),
          ),
        );
        i++;
      }
    }

    return Center(child: RichText(text: TextSpan(children: spans)));
  }
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        SizedBox(width: 4),
        Expanded(child: Divider(thickness: 1, color: AppColors.divider)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text('Or'),
        ),
        Expanded(child: Divider(thickness: 1, color: AppColors.divider)),
        SizedBox(width: 4),
      ],
    );
  }
}

class _GoogleG extends StatelessWidget {
  const _GoogleG({this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: size,
      width: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: size,
            width: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.divider),
              color: Colors.white,
            ),
          ),
          Text(
            'G',
            style: GoogleFonts.poppins(
              fontSize: size * 0.9,
              fontWeight: FontWeight.w800,
              color: const Color(0xFF4285F4),
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}
