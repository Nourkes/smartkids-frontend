// lib/payments/payment_screen.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// ✅ AJOUTE CET IMPORT pour récupérer headers/token/timeout
import '../../config/api_config.dart';

enum PayPlan { inscription, activite }
enum PayType { mensuelle, trimestrielle }

class PaymentScreen extends StatefulWidget {
  final String quoteUrl;
  final String confirmUrl;

  const PaymentScreen({
    super.key,
    required this.quoteUrl,
    required this.confirmUrl,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  // Données serveur
  double? _montantDu;   // dû "maintenant"
  double? _mensuel;     // plein mensuel (scolarité)
  bool _lockedFirstMonth = false; // 1er mois => UI verrouillée par le lien

  // État UI
  PayPlan _plan = PayPlan.inscription;
  PayType _type = PayType.mensuelle;

  // Champs visuels (non validés)
  final _nameCtrl = TextEditingController();
  final _cardCtrl = TextEditingController();
  final _cvvCtrl  = TextEditingController();
  String? _month;
  String? _year;

  @override
  void initState() {
    super.initState();
    _fetchQuote();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cardCtrl.dispose();
    _cvvCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchQuote() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // ✅ ENVOIE LES HEADERS (Authorization + JSON) + TIMEOUT
      final r = await http
          .get(Uri.parse(widget.quoteUrl), headers: ApiConfig.headers)
          .timeout(ApiConfig.timeout);

      if (r.statusCode != 200) {
        // Essaie d'extraire le message d'erreur du backend
        String msg = 'Erreur ${r.statusCode} : ${r.reasonPhrase}';
        try {
          final jr = json.decode(r.body);
          if (jr is Map && jr['message'] is String) {
            msg = 'Erreur ${r.statusCode} : ${jr['message']}';
          }
        } catch (_) {}
        throw Exception(msg);
      }

      final decoded = json.decode(r.body);
      final Map<String, dynamic> j =
      decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};

      final Map<String, dynamic> d = j['quote_details'] is Map
          ? Map<String, dynamic>.from(j['quote_details'] as Map)
          : <String, dynamic>{};

      final Map<String, dynamic> pricing = j['pricing'] is Map
          ? Map<String, dynamic>.from(j['pricing'] as Map)
          : <String, dynamic>{};

      setState(() {
        _montantDu = (j['montant_du'] as num?)?.toDouble();
        _mensuel   = (d['montant_mensuel'] as num?)?.toDouble();
        _mensuel ??= (pricing['mensuel'] as num?)?.toDouble();

        _lockedFirstMonth = j['is_first_month'] == true;

        final planStr = (j['plan'] ?? '').toString().toLowerCase();
        _plan = (planStr == 'activite') ? PayPlan.activite : PayPlan.inscription;

        // pour activité, le type n’a aucun effet (mais on ne touche pas l’UI)
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  String _money(num? v) {
    if (v == null) return '—';
    final asDouble = v.toDouble();
    final hasDecimals = (asDouble % 1) != 0;
    return (hasDecimals ? asDouble.toStringAsFixed(3) : asDouble.toStringAsFixed(0)) + ' DT';
  }

  double? get _montantAffiche {
    // Activité : on affiche exactement le montant du devis
    if (_plan == PayPlan.activite) return _montantDu;
    // 1er mois d’inscription : respecter le montant serveur (prorata)
    if (_lockedFirstMonth) return _montantDu;

    // Scolarité après 1er mois : mensuel/trimestriel
    final mensuel = _mensuel ?? _montantDu;
    if (mensuel == null) return null;
    return _type == PayType.trimestrielle ? mensuel * 3 : mensuel;
  }

  Future<void> _confirm() async {
    if (_submitting) return;
    setState(() => _submitting = true);

    try {
      // ✅ ENVOIE AUSSI LES HEADERS + corps en JSON (conforme à ApiConfig.headers)
      final r = await http
          .post(
        Uri.parse(widget.confirmUrl),
        headers: ApiConfig.headers,
        body: jsonEncode({'methode': 'en_ligne'}),
      )
          .timeout(ApiConfig.timeout);

      if (r.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Paiement confirmé ✅')),
        );
        if (mounted) Navigator.pop(context);
      } else if (r.statusCode == 410) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lien expiré.')),
        );
      } else {
        String msg = 'Échec : ${r.statusCode}';
        try {
          final jr = json.decode(r.body);
          if (jr is Map && jr['message'] is String) {
            msg = 'Échec ${r.statusCode} : ${jr['message']}';
          }
        } catch (_) {}
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur réseau : $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Details de Paiement'),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ---------- Plan ----------
            Text('Plan', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            AbsorbPointer(
              absorbing: _lockedFirstMonth || _plan == PayPlan.activite,
              child: Opacity(
                opacity: (_lockedFirstMonth || _plan == PayPlan.activite) ? 0.6 : 1,
                child: SegmentedButton<PayPlan>(
                  segments: const [
                    ButtonSegment(value: PayPlan.inscription, label: Text('Inscription')),
                    ButtonSegment(value: PayPlan.activite,    label: Text('Activité')),
                  ],
                  selected: {_plan},
                  onSelectionChanged: (s) => setState(() => _plan = s.first),
                ),
              ),
            ),
            if (_lockedFirstMonth || _plan == PayPlan.activite)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Plan fixé par le lien',
                  style: TextStyle(fontStyle: FontStyle.italic, fontSize: 12),
                ),
              ),
            const SizedBox(height: 16),

            // ---------- Type ----------
            Text('Type', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            if (_lockedFirstMonth)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).dividerColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Mensuelle'),
                    Icon(Icons.lock, size: 18),
                  ],
                ),
              )
            else
              AbsorbPointer(
                absorbing: _plan == PayPlan.activite,
                child: Opacity(
                  opacity: _plan == PayPlan.activite ? 0.5 : 1,
                  child: DropdownButtonFormField<PayType>(
                    value: _type,
                    items: const [
                      DropdownMenuItem(value: PayType.mensuelle, child: Text('Mensuelle')),
                      DropdownMenuItem(value: PayType.trimestrielle, child: Text('Trimestrielle')),
                    ],
                    onChanged: (v) => setState(() => _type = v ?? PayType.mensuelle),
                    decoration: const InputDecoration(border: OutlineInputBorder()),
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // ---------- Montant ----------
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Montant à payer'),
                Text(
                  _money(_montantAffiche),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ---------- Méthodes visuelles ----------
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Text('Payment Method'),
                  Spacer(),
                  Icon(Icons.payment),
                  SizedBox(width: 8),
                  Icon(Icons.credit_card),
                  SizedBox(width: 8),
                  Icon(Icons.account_balance_wallet),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ---------- Champs fictifs ----------
            const Text('Name on card'),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                hintText: 'John Doe',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            const Text('Card number'),
            const SizedBox(height: 8),
            TextField(
              controller: _cardCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: '0000 0000 0000 0000',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),

            const Text('Card expiration'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _month,
                    decoration: const InputDecoration(
                        border: OutlineInputBorder(), hintText: 'Month'),
                    items: List.generate(12, (i) {
                      final m = (i + 1).toString().padLeft(2, '0');
                      return DropdownMenuItem(value: m, child: Text(m));
                    }),
                    onChanged: (v) => setState(() => _month = v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _year,
                    decoration: const InputDecoration(
                        border: OutlineInputBorder(), hintText: 'Year'),
                    items: List.generate(12, (i) {
                      final y = (DateTime.now().year + i).toString();
                      return DropdownMenuItem(value: y, child: Text(y));
                    }),
                    onChanged: (v) => setState(() => _year = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            const Text('Card security Code'),
            const SizedBox(height: 8),
            TextField(
              controller: _cvvCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                counterText: '',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.help_outline),
              ),
            ),
            const SizedBox(height: 20),

            // ---------- Confirmer ----------
            FilledButton(
              onPressed: _submitting ? null : _confirm,
              child: Text(_submitting ? 'Traitement…' : 'Confirmer'),
            ),
          ],
        ),
      ),
    );
  }
}
