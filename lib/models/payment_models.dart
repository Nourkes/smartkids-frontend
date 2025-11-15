// lib/payments/payment_models.dart
import 'dart:convert';

enum PaymentType { inscription, activite }
enum PaymentPlan { mensuel, trimestriel }

PaymentType parseType(Object? v) =>
    (v?.toString().toLowerCase() == 'activite') ? PaymentType.activite : PaymentType.inscription;

PaymentPlan parsePlan(Object? v) =>
    (v?.toString().toLowerCase() == 'trimestriel') ? PaymentPlan.trimestriel : PaymentPlan.mensuel;

String money(num? v) {
  if (v == null) return '—';
  return v.toStringAsFixed(v % 1 == 0 ? 0 : 3);
}

/// Détails techniques de la quote (backend "quote_details")
class QuoteDetails {
  final int? periodeIndex;
  final String? periodeStart;
  final String? periodeEnd;
  final double? montantDu;
  final double? montantMensuel;
  final String? echeance;

  QuoteDetails({
    this.periodeIndex,
    this.periodeStart,
    this.periodeEnd,
    this.montantDu,
    this.montantMensuel,
    this.echeance,
  });

  factory QuoteDetails.fromJson(Map<String, dynamic>? j) {
    if (j == null) return QuoteDetails();
    return QuoteDetails(
      periodeIndex: j['periode_index'] as int?,
      periodeStart: j['periode_start'] as String?,
      periodeEnd:   j['periode_end']   as String?,
      montantDu:    (j['montant_du'] as num?)?.toDouble(),
      montantMensuel: (j['montant_mensuel'] as num?)?.toDouble(),
      echeance: j['echeance'] as String?,
    );
  }
}

/// Réponse publique /public/payments/{token}/quote
class PublicQuote {
  final PaymentType type;
  final PaymentPlan? plan; // peut être null côté activité
  final double? montantDu;
  final double? montantInitial;
  final String? dateEcheance;
  final QuoteDetails details;

  PublicQuote({
    required this.type,
    this.plan,
    this.montantDu,
    this.montantInitial,
    this.dateEcheance,
    required this.details,
  });

  factory PublicQuote.fromJson(Map<String, dynamic> j) {
    return PublicQuote(
      type: parseType(j['type']),
      plan: j['plan'] == null ? null : parsePlan(j['plan']),
      montantDu: (j['montant_du'] as num?)?.toDouble(),
      montantInitial: (j['montant_initial'] as num?)?.toDouble(),
      dateEcheance: j['date_echeance'] as String?,
      details: QuoteDetails.fromJson(j['quote_details'] as Map<String, dynamic>?),
    );
  }

  static PublicQuote decode(String body) =>
      PublicQuote.fromJson(json.decode(body) as Map<String, dynamic>);
}
