// lib/payments/payment_welcome_screen.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'payment_screen.dart';

class PaymentWelcomeScreen extends StatefulWidget {
  final String quoteUrl;
  final String confirmUrl;
  const PaymentWelcomeScreen({super.key, required this.quoteUrl, required this.confirmUrl});

  @override
  State<PaymentWelcomeScreen> createState() => _PaymentWelcomeScreenState();
}

class _PaymentWelcomeScreenState extends State<PaymentWelcomeScreen> {
  bool _loading = true;
  String? _error;

  double? _mensuel;        // depuis pricing.mensuel
  double? _trimestriel;    // depuis pricing.trimestriel (ou fallback = mensuel*3)
  double? _anneeTotal;     // optionnel: pricing.annee_total
  String? _deadline;       // date_echeance (ou quote_details.echeance)

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() { _loading = true; _error = null; });
    try {
      final r = await http.get(Uri.parse(widget.quoteUrl));
      if (r.statusCode != 200) throw Exception('Erreur ${r.statusCode} : ${r.reasonPhrase}');

      final root = json.decode(r.body);
      final Map<String, dynamic> j = root is Map ? Map<String, dynamic>.from(root) : {};
      final Map<String, dynamic> pricing = j['pricing'] is Map
          ? Map<String, dynamic>.from(j['pricing'] as Map)
          : {};
      final Map<String, dynamic> d = j['quote_details'] is Map
          ? Map<String, dynamic>.from(j['quote_details'] as Map)
          : {};

      final mensuel = (pricing['mensuel'] as num?)?.toDouble();
      final trimestriel = (pricing['trimestriel'] as num?)?.toDouble()
          ?? (mensuel == null ? null : mensuel * 3);
      final anneeTotal = (pricing['annee_total'] as num?)?.toDouble();
      final deadline = (j['date_echeance'] as String?) ?? d['echeance'] as String?;

      setState(() {
        _mensuel = mensuel;
        _trimestriel = trimestriel;
        _anneeTotal = anneeTotal;
        _deadline = deadline;
        _loading = false;
      });
    } catch (e) {
      setState(() { _error = '$e'; _loading = false; });
    }
  }

  String _money(num? v) => v == null ? '—' : (v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(3)) + ' DT';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Paiement SmartKids'), centerTitle: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Bienvenue !', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text(
            "Notre kindergarten vous souhaite la bienvenue 💜\n\n"
                "Voici nos tarifs indicatifs. Le règlement se fera sur l’écran suivant.",
          ),
          const SizedBox(height: 20),

          Card(
            elevation: 0.5,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Tarifs', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                _line('Mensuel (config)', _money(_mensuel)),
                _line('Trimestriel (3 ×)', _money(_trimestriel)),
                if (_anneeTotal != null) _line('Total annuel', _money(_anneeTotal!)),
                const Divider(height: 24),
                _line('Date limite de paiement', _deadline ?? '—'),
              ]),
            ),
          ),

          const SizedBox(height: 24),
          FilledButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PaymentScreen(
                    quoteUrl: widget.quoteUrl,
                    confirmUrl: widget.confirmUrl,
                    allowPlanChoice: true, // ✅ UNIQUEMENT ici
                  ),
                ),
              );

            },
            child: const Text('Continuer vers le paiement'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _fetch,
            icon: const Icon(Icons.refresh),
            label: const Text('Recharger'),
          ),
        ]),
      ),
    );
  }

  Widget _line(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: Text(k)),
        const SizedBox(width: 8),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
