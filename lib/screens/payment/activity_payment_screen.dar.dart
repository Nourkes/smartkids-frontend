import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/activite.dart';
import '../../models/enfant.dart';
import '../../services/api_service.dart' show ApiException, ApiService; // getEnfantsParent()
import '../../services/parent_activites_api.dart'; // participer()

class ActivityPaymentScreen extends StatefulWidget {
  const ActivityPaymentScreen({
    super.key,
    required this.activite,
    this.enfantId, // si déjà choisi en amont
  });

  final Activite activite;
  final int? enfantId;

  @override
  State<ActivityPaymentScreen> createState() => _ActivityPaymentScreenState();
}

class _ActivityPaymentScreenState extends State<ActivityPaymentScreen> {
  int? _enfantId;
  bool _loadingChildren = true;
  String? _loadErr;
  List<Enfant> _children = [];

  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _enfantId = widget.enfantId;
    _loadChildren();
  }

  Future<void> _loadChildren() async {
    try {
      final list = await ApiService.getEnfantsParent();
      if (!mounted) return;
      setState(() {
        _children = list;
        _loadingChildren = false;

        // Auto-sélection si 1 enfant avec id non-null
        if (_enfantId == null && _children.length == 1 && _children.first.id != null) {
          _enfantId = _children.first.id;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingChildren = false;
        _loadErr = '$e';
      });
    }
  }

  // Construit un affichage "Prénom Nom" même si le modèle n'a pas displayName
  String _enfantName(Enfant e) {
    final prenom = (e.prenom ?? '').trim();
    final nom    = (e.nom ?? '').trim();
    final s = [prenom, nom].where((x) => x.isNotEmpty).join(' ').trim();
    return s.isEmpty ? 'Enfant' : s;
  }

  String get _prixPretty =>
      widget.activite.prix == null || widget.activite.prix!.trim().isEmpty
          ? 'Gratuit'
          : widget.activite.prix!;

  bool get _isFree {
    final p = widget.activite.prix?.replaceAll(RegExp(r'[^0-9\.,]'), '') ?? '';
    final v = double.tryParse(p.replaceAll(',', '.')) ?? 0;
    return v <= 0;
  }

  Future<void> _participer() async {
    if (_enfantId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choisis un enfant.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      // 1) Participation + "paiement" enregistré en BD (pas de gateway)
      final methode = _isFree ? null : 'db'; // ⬅️ adapte la valeur si ton backend attend autre chose
      final res = await ParentActivitesApi.participer(
        activiteId: widget.activite.id,
        enfantId: _enfantId!,
        methodePaiement: methode,
      );

      // Le backend peut renvoyer { data: {...} } ou direct {...}
      final _ = (res['data'] ?? res) as Map<String, dynamic>;

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PaymentSuccessScreen(
            title: _isFree ? 'Participation confirmée' : 'Participation enregistrée',
            subtitle: _isFree
                ? 'Votre inscription a bien été enregistrée.'
                : "Le paiement est marqué comme 'BD uniquement'. Aucun débit réel n’a été effectué.",
          ),
        ),
      );
    } on ApiException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.activite;

    return Scaffold(
      appBar: AppBar(title: const Text('Participation & Paiement')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.nom, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    [a.dateActivite ?? '', a.time ?? ''].where((s) => s.isNotEmpty).join(' • '),
                    style: GoogleFonts.poppins(color: Colors.black54),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Chip(label: Text('Prix: $_prixPretty')),
                      const SizedBox(width: 8),
                      if ((a.type ?? '').isNotEmpty)
                        Chip(label: Text(a.type!)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _Card(
              child: _loadingChildren
                  ? const Padding(
                padding: EdgeInsets.all(12),
                child: LinearProgressIndicator(minHeight: 3),
              )
                  : _loadErr != null
                  ? Padding(
                padding: const EdgeInsets.all(12),
                child: Text('Erreur chargement enfants: $_loadErr'),
              )
                  : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sélectionner l’enfant', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  if (_children.isEmpty)
                    Text('Aucun enfant trouvé.', style: GoogleFonts.poppins(color: Colors.black54)),

                  // mapping corrigé : id non-null + libellé local
                  ..._children
                      .where((e) => e.id != null)
                      .map((e) {
                    final int id = e.id!; // sûr, filtré ci-dessus
                    return RadioListTile<int>(
                      value: id,
                      groupValue: _enfantId,
                      onChanged: (v) => setState(() => _enfantId = v),
                      title: Text(_enfantName(e), style: GoogleFonts.poppins()),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _submitting ? null : _participer,
                child: _submitting
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(_isFree ? 'Confirmer la participation' : 'Enregistrer en base'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Padding(padding: const EdgeInsets.all(12), child: child),
    );
  }
}

class PaymentSuccessScreen extends StatelessWidget {
  const PaymentSuccessScreen({super.key, this.title = 'Succès', this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final emojis = ['🎉','✅','🎈','🌟','👏'];
    final e = emojis[Random().nextInt(emojis.length)];
    return Scaffold(
      appBar: AppBar(title: const Text('Confirmation')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(e, style: const TextStyle(fontSize: 48)),
              const SizedBox(height: 10),
              Text(title, style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600)),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(subtitle!, textAlign: TextAlign.center, style: GoogleFonts.poppins(color: Colors.black54)),
              ],
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('Fermer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
