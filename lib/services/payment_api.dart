// lib/payments/payment_api.dart
import 'package:http/http.dart' as http;
import '../../models/payment_models.dart';

class PublicPaymentApi {
  const PublicPaymentApi();

  Future<PublicQuote> fetchQuote(String quoteUrl) async {
    final r = await http.get(Uri.parse(quoteUrl));
    if (r.statusCode != 200) {
      throw Exception('Erreur ${r.statusCode} : ${r.reasonPhrase}');
    }
    return PublicQuote.decode(r.body);
  }

  /// Confirme le paiement (le backend calcule le montant et finalise)
  Future<void> confirm(String confirmUrl,
      {String methode = 'en_ligne', String? reference, String? remarques}) async {
    final r = await http.post(Uri.parse(confirmUrl), body: {
      'methode': methode,
      if (reference != null) 'reference': reference,
      if (remarques != null) 'remarques': remarques,
    });
    if (r.statusCode != 200) {
      if (r.statusCode == 410) {
        throw Exception('Lien expiré. Veuillez demander un nouveau lien.');
      }
      throw Exception('Échec de confirmation: ${r.statusCode}');
    }
  }
}
