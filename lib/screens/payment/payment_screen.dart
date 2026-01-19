import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../../config/api_config.dart';
import '../../theme/app_colors.dart';

enum PayPlan { inscription, activite }
enum PayType { mensuelle, trimestrielle, annuelle }

class PaymentScreen extends StatefulWidget {
  final String quoteUrl;
  final String confirmUrl;
  final bool allowPlanChoice; // ✅ contrôle depuis PaymentWelcomeScreen

  const PaymentScreen({
    super.key,
    required this.quoteUrl,
    required this.confirmUrl,
    this.allowPlanChoice = false, // par défaut ❌ (activités)
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  double? _montantDu;
  double? _mensuel;
  bool _lockedFirstMonth = true;

  PayPlan _plan = PayPlan.inscription;
  PayType _type = PayType.mensuelle;

  final _nameCtrl = TextEditingController();
  final _cardCtrl = TextEditingController();
  final _cvvCtrl = TextEditingController();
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

  // ===================== API =====================

  Future<void> _fetchQuote() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final r = await http
          .get(Uri.parse(widget.quoteUrl), headers: ApiConfig.headers)
          .timeout(ApiConfig.timeout);

      if (r.statusCode != 200) throw Exception('Erreur ${r.statusCode}');

      final root = json.decode(r.body);
      final Map<String, dynamic> j =
      root is Map ? Map<String, dynamic>.from(root) : {};

      final Map<String, dynamic> d =
      j['quote_details'] is Map
          ? Map<String, dynamic>.from(j['quote_details'])
          : {};

      final Map<String, dynamic> pricing =
      j['pricing'] is Map
          ? Map<String, dynamic>.from(j['pricing'])
          : {};

      setState(() {
        _montantDu = (j['montant_du'] as num?)?.toDouble();
        _mensuel = (d['montant_mensuel'] as num?)?.toDouble()
            ?? (pricing['mensuel'] as num?)?.toDouble();

        // ✅ seul moment où on DÉBLOQUE
        _lockedFirstMonth = j['quote_details'] != null;

        if (_lockedFirstMonth) {
          _type = PayType.mensuelle;
        }

        _loading = false;
      });

    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _confirm() async {
    if (_submitting) return;
    setState(() => _submitting = true);

    try {
      final r = await http
          .post(
        Uri.parse(widget.confirmUrl),
        headers: ApiConfig.headers,
        body: jsonEncode({
          'methode': 'en_ligne',
          // ⬇️ optionnel plus tard :
          // 'type_paiement': _type.name,
        }),
      )
          .timeout(ApiConfig.timeout);

      if (r.statusCode == 200 && mounted) {
        Navigator.pop(context, true);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // ===================== LOGIQUE MONTANT =====================

  double? get _displayedAmount {
    // 🔒 1er mois : le backend décide (montant_du)
    if (_lockedFirstMonth) {
      if (_montantDu != null && _montantDu! > 0) {
        return _montantDu;
      }
      return _mensuel; // fallback sécurité
    }

    // 🔓 Pas 1er mois : choix autorisé
    if (widget.allowPlanChoice && _mensuel != null) {
      switch (_type) {
        case PayType.mensuelle:
          return _mensuel;

        case PayType.trimestrielle:
          return _mensuel! * 3;

        case PayType.annuelle:
          return _mensuel! * 12;
      }
    }

    // 🧯 Fallback final
    return _montantDu ?? _mensuel;
  }



  // ===================== UI HELPERS =====================

  InputDecoration _decoration({String? hint, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.fieldFill,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.fieldBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.fieldBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.lavender, width: 1.5),
      ),
      suffixIcon: suffix,
    );
  }

  String _money(num? v) => v == null ? '—' : '${v.toStringAsFixed(0)} DT';

  // ===================== DATE PICKER =====================

  Future<void> _pickExpiryWithCalendar(BuildContext context) async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(
        int.tryParse(_year ?? '') ?? now.year,
        int.tryParse(_month ?? '') ?? now.month,
        1,
      ),
      firstDate: DateTime(now.year, now.month),
      lastDate: DateTime(now.year + 10, 12),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            dialogBackgroundColor: AppColors.pageBg,
            colorScheme: const ColorScheme.light(
              primary: AppColors.lavender,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _month = picked.month.toString().padLeft(2, '0');
        _year = picked.year.toString();
      });
    }
  }

  // ===================== BUILD =====================

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.chevron_left_rounded, size: 30, color: AppColors.pink),
          onPressed: () => Navigator.of(context).pop(),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Détails de paiement',
          style: TextStyle(fontWeight: FontWeight.w500, color: AppColors.pink),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.black38),
            onPressed: _loading ? null : _fetchQuote,
          ),
        ],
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
            Text('Montant à payer', style: t.titleMedium),
            const SizedBox(height: 6),
            Text(
              _money(_displayedAmount),
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 18,
              ),
            ),


            // 🔽 Choix mensuel / trimestriel (UNIQUEMENT inscription)
            if (!_loading && widget.allowPlanChoice && !_lockedFirstMonth)...[
              const SizedBox(height: 12),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Mensuel'),
                    selected: _type == PayType.mensuelle,
                    onSelected: (_) => setState(() => _type = PayType.mensuelle),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Trimestriel'),
                    selected: _type == PayType.trimestrielle,
                    onSelected: (_) => setState(() => _type = PayType.trimestrielle),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Annuel'),
                    selected: _type == PayType.annuelle,
                    onSelected: (_) => setState(() => _type = PayType.annuelle),
                  ),
                ],
              ),
            ],




            const SizedBox(height: 20),

            Text('Name on card', style: t.bodyMedium),
            const SizedBox(height: 8),
            TextField(controller: _nameCtrl, decoration: _decoration(hint: 'John Doe')),

            const SizedBox(height: 16),
            Text('Card number', style: t.bodyMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _cardCtrl,
              keyboardType: TextInputType.number,
              decoration: _decoration(hint: '0000 0000 0000 0000'),
            ),

            const SizedBox(height: 16),
            Text('Card expiration', style: t.bodyMedium),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _pickExpiryWithCalendar(context),
              child: InputDecorator(
                decoration: _decoration(suffix: const Icon(Icons.calendar_today)),
                child: Text(
                  (_month != null && _year != null) ? '$_month / $_year' : 'MM / YYYY',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),

            const SizedBox(height: 16),
            Text('Card security code', style: t.bodyMedium),
            const SizedBox(height: 8),
            TextField(
              controller: _cvvCtrl,
              maxLength: 4,
              keyboardType: TextInputType.number,
              decoration: _decoration(suffix: const Icon(Icons.help_outline)),
            ),

            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitting ? null : _confirm,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.lavender,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(_submitting ? 'Traitement…' : 'Confirmer'),
            ),
          ],
        ),
      ),
    );
  }
}
