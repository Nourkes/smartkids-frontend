import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:smartkids_clean/services/auth_service.dart';
import 'package:smartkids_clean/theme/app_colors.dart';
import 'package:smartkids_clean/screens/admin/admin_dashboard.dart';
import 'package:smartkids_clean/screens/educateur/educateur_dashboard.dart';
import 'package:smartkids_clean/screens/parent/parent_dashboard.dart';

/// ---------- 1) Choix de la méthode ----------
class ChangePwdMethodScreen extends StatefulWidget {
  static const route = '/change-pwd/method';
  const ChangePwdMethodScreen({super.key});

  @override
  State<ChangePwdMethodScreen> createState() => _ChangePwdMethodScreenState();
}

class _ChangePwdMethodScreenState extends State<ChangePwdMethodScreen> {
  String _selected = 'email'; // 'email' | 'sms'

  @override
  Widget build(BuildContext context) {
    final email = context.watch<AuthService>().currentUser?.email ?? '—';

    Widget tile({
      required IconData icon,
      required String title,
      required String subtitle,
      required String value,
      bool enabled = true,
    }) {
      final active = _selected == value && enabled;
      return InkWell(
        onTap: enabled ? () => setState(() => _selected = value) : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: Colors.white,
            border: Border.all(
              color: enabled
                  ? (active ? AppColors.lavender : AppColors.fieldBorder)
                  : AppColors.divider,
              width: active ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.fieldFill,
                child: Icon(icon, color: AppColors.lavender),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontSize: 13, color: Colors.black54)),
                  ],
                ),
              ),
              Icon(active ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: enabled ? AppColors.lavender : AppColors.divider),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: const Text('Changer mot de passe'),
        backgroundColor: Colors.white, foregroundColor: Colors.black87, elevation: 0.5,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Sélectionnez le moyen pour sécuriser/mettre à jour votre mot de passe',
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.black54)),
          const SizedBox(height: 16),
          tile(icon: Icons.email_outlined, title: 'Email', subtitle: email, value: 'email'),
          const SizedBox(height: 12),
          tile(
            icon: Icons.phone_outlined,
            title: 'Phone number',
            subtitle: '(entrez le numéro à l’étape suivante)',
            value: 'sms',
            enabled: true, // si ton backend SMS n’est pas prêt, passe à false
          ),
          const Spacer(),
          SizedBox(
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.lavender,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () {
                Navigator.of(context).pushReplacementNamed(
                  ChangePwdContactScreen.route,
                  arguments: _selected,
                );
              },
              child: const Text('Continuer'),
            ),
          ),
        ]),
      ),
    );
  }
}

/// ---------- 2) Saisir l’email ou le téléphone ----------
class ChangePwdContactScreen extends StatefulWidget {
  static const route = '/change-pwd/contact';
  const ChangePwdContactScreen({super.key});

  @override
  State<ChangePwdContactScreen> createState() => _ChangePwdContactScreenState();
}

class _ChangePwdContactScreenState extends State<ChangePwdContactScreen> {
  final _ctrl = TextEditingController();
  bool _loading = false;
  late String _channel; // 'email' | 'sms'

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _channel = (ModalRoute.of(context)?.settings.arguments as String?) ?? 'email';
    if (_channel == 'email') {
      final email = context.read<AuthService>().currentUser?.email;
      if (email != null) _ctrl.text = email;
    }
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _send() async {
    final value = _ctrl.text.trim();
    if (value.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Veuillez renseigner ce champ')));
      return;
    }
    setState(() => _loading = true);
    final auth = context.read<AuthService>();
    final ok = await auth.sendFirstLoginCode(channel: _channel, destination: value);
    setState(() => _loading = false);

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushReplacementNamed(ChangePwdOtpScreen.route, arguments: _channel);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.lastError ?? 'Erreur d’envoi du code'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEmail = _channel == 'email';
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: const Text('Changer mot de passe'),
        backgroundColor: Colors.white, foregroundColor: Colors.black87, elevation: 0.5,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(
            isEmail
                ? 'Veuillez saisir votre email pour recevoir le code'
                : 'Veuillez saisir votre numéro pour recevoir le code',
            style: GoogleFonts.poppins(color: Colors.black54),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _ctrl,
            keyboardType: isEmail ? TextInputType.emailAddress : TextInputType.phone,
            decoration: InputDecoration(
              labelText: isEmail ? 'Enter your email' : 'Enter your number',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const Spacer(),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: _loading ? null : _send,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.lavender,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _loading
                  ? const SizedBox(height: 20, width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)))
                  : const Text('Reset password'),
            ),
          ),
        ]),
      ),
    );
  }
}

/// ---------- 3) OTP ----------
class ChangePwdOtpScreen extends StatefulWidget {
  static const route = '/change-pwd/otp';
  const ChangePwdOtpScreen({super.key});

  @override
  State<ChangePwdOtpScreen> createState() => _ChangePwdOtpScreenState();
}

class _ChangePwdOtpScreenState extends State<ChangePwdOtpScreen> {
  final _boxes = List.generate(6, (_) => TextEditingController());
  final _nodes = List.generate(6, (_) => FocusNode());
  bool _verifying = false;
  int _sec = 30;
  Timer? _t;
  late String _channel;

  String get _code => _boxes.map((c) => c.text).join();

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _sec = _sec > 0 ? _sec - 1 : 0);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _channel = (ModalRoute.of(context)?.settings.arguments as String?) ?? 'email';
  }

  @override
  void dispose() {
    _t?.cancel();
    for (final c in _boxes) c.dispose();
    for (final n in _nodes) n.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code à 6 chiffres')));
      return;
    }
    setState(() => _verifying = true);
    final auth = context.read<AuthService>();
    final ok = await auth.verifyFirstLoginCode(_code);
    setState(() => _verifying = false);

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushReplacementNamed(ChangePwdNewPassScreen.route);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.lastError ?? 'Code invalide/expiré'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _resend() async {
    if (_sec > 0) return;
    final auth = context.read<AuthService>();
    final ok = await auth.sendFirstLoginCode(channel: _channel);
    if (ok) setState(() => _sec = 30);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Code renvoyé' : (auth.lastError ?? 'Erreur')), backgroundColor: ok ? Colors.green : Colors.red),
    );
  }

  Widget _otpBox(int i) {
    return SizedBox(
      width: 54,
      child: TextField(
        controller: _boxes[i],
        focusNode: _nodes[i],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        decoration: const InputDecoration(
          counterText: '',
          border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
        ),
        onChanged: (v) {
          if (v.isNotEmpty && i < 5) _nodes[i + 1].requestFocus();
          if (v.isEmpty && i > 0) _nodes[i - 1].requestFocus();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = context.watch<AuthService>().currentUser?.email ?? '';
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: const Text('Enter verification code'),
        backgroundColor: Colors.white, foregroundColor: Colors.black87, elevation: 0.5,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(
            _channel == 'email'
                ? 'We have sent the verification code to $email'
                : 'We have sent the verification code to your mobile number',
            style: GoogleFonts.poppins(color: Colors.black54),
          ),
          const SizedBox(height: 22),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: List.generate(6, _otpBox)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('00:${_sec.toString().padLeft(2, '0')}'),
            const SizedBox(width: 10),
            TextButton(onPressed: _sec == 0 ? _resend : null, child: const Text('Resent it')),
          ]),
          const Spacer(),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: _verifying ? null : _verify,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.lavender,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _verifying
                  ? const SizedBox(height: 20, width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)))
                  : const Text('Verify'),
            ),
          ),
        ]),
      ),
    );
  }
}

/// ---------- 4) Nouveau mot de passe ----------
class ChangePwdNewPassScreen extends StatefulWidget {
  static const route = '/change-pwd/new';
  const ChangePwdNewPassScreen({super.key});

  @override
  State<ChangePwdNewPassScreen> createState() => _ChangePwdNewPassScreenState();
}

class _ChangePwdNewPassScreenState extends State<ChangePwdNewPassScreen> {
  final _p1 = TextEditingController();
  final _p2 = TextEditingController();
  bool _o1 = true, _o2 = true, _saving = false;

  @override
  void dispose() { _p1.dispose(); _p2.dispose(); super.dispose(); }

  Future<void> _save() async {
    final p1 = _p1.text, p2 = _p2.text;
    if (p1.length < 8) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('8 caractères minimum')));
      return;
    }
    if (p1 != p2) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Les mots de passe ne correspondent pas')));
      return;
    }
    setState(() => _saving = true);
    final auth = context.read<AuthService>();
    final ok = await auth.resetFirstLoginPassword(p1, p2);
    setState(() => _saving = false);

    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.lastError ?? 'Erreur'), backgroundColor: Colors.red),
      );
      return;
    }
    // route selon rôle
    final u = auth.currentUser;
    String route = '/smartkids_home';
    if (u != null) {
      switch (u.role) {
        case 'admin': route = AdminDashboard.route; break;
        case 'educateur': route = EducateurDashboard.route; break;
        case 'parent': route = ParentDashboard.route; break;
      }
    }
    Navigator.of(context).pushReplacementNamed(route);
  }

  InputDecoration _dec(String label, bool isObscure, VoidCallback toggle) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      suffixIcon: IconButton(
        icon: Icon(isObscure ? Icons.visibility_off : Icons.visibility),
        onPressed: toggle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        title: const Text('Enter New password'),
        backgroundColor: Colors.white, foregroundColor: Colors.black87, elevation: 0.5,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Please enter your new password', style: GoogleFonts.poppins(color: Colors.black54)),
          const SizedBox(height: 18),
          TextField(
            controller: _p1,
            obscureText: _o1,
            decoration: _dec('Enter New password', _o1, () => setState(() => _o1 = !_o1)),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _p2,
            obscureText: _o2,
            decoration: _dec('Re-Enter New password', _o2, () => setState(() => _o2 = !_o2)),
          ),
          const Spacer(),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.lavender,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _saving
                  ? const SizedBox(height: 20, width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)))
                  : const Text('Update password'),
            ),
          ),
        ]),
      ),
    );
  }
}
