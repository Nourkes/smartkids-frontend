// lib/screens/activitiesdetails.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

import '../models/activite.dart';
import '../config/api_config.dart';
import 'payment/payment_screen.dart';
import '../theme/app_colors.dart';

enum _SnackKind { success, info, error }

String _actQuoteUrl(int activiteId, int enfantId) =>
    '${ApiConfig.baseUrl}/parent/activites/$activiteId/payment/quote?enfant_id=$enfantId';

String _actConfirmUrl(int activiteId, int enfantId) =>
    '${ApiConfig.baseUrl}/parent/activites/$activiteId/payment/confirm?enfant_id=$enfantId';

String _actParticiperUrl(int activiteId) =>
    '${ApiConfig.baseUrl}/parent/activites/$activiteId/participer';

class ActivitiesDetailsSheet extends StatefulWidget {
  final Activite item;

  /// ✅ enfant choisi dans ActivitesPage (comme ReportCard)
  final int? enfantId;

  const ActivitiesDetailsSheet({
    super.key,
    required this.item,
    required this.enfantId,
  });

  @override
  State<ActivitiesDetailsSheet> createState() => _ActivitiesDetailsSheetState();
}

class _ActivitiesDetailsSheetState extends State<ActivitiesDetailsSheet> {
  bool _submitting = false;

  double _priceAsDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim()) ?? 0;
    return 0;
  }

  int _idAsInt(dynamic v) {
    if (v is int) return v;
    return int.tryParse('${v ?? ''}') ?? 0;
  }

  String _cleanIsoDate(String s) {
    final v = s.trim();
    if (v.isEmpty) return v;
    if (v.contains('T')) return v.split('T').first;
    return v;
  }
  Future<bool> _precheckBeforePayment({
    required String quoteUrl,
    required ScaffoldMessengerState messenger,
  }) async {
    try {
      final r = await http
          .get(Uri.parse(quoteUrl), headers: ApiConfig.headers)
          .timeout(ApiConfig.timeout);

      if (r.statusCode == 200) return true; // ✅ ok => on peut payer

      // Sinon => lire message
      String msg = 'Erreur (${r.statusCode})';
      try {
        final j = jsonDecode(utf8.decode(r.bodyBytes));
        if (j is Map) msg = (j['message'] ?? j['error'] ?? msg).toString();
      } catch (_) {}

      final lower = msg.toLowerCase();
      final already = r.statusCode == 409 ||
          lower.contains('déjà') ||
          lower.contains('deja') ||
          lower.contains('already') ||
          lower.contains('inscrit') ||
          lower.contains('existe');

      if (already) {
        // ✅ fermer la sheet puis afficher snack info
        Navigator.pop(context, false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showModernSnackWith(
            messenger,
            message: 'Déjà inscrit(e) à cette activité ',
            kind: _SnackKind.info,
          );
        });
        return false;
      }

      _showModernSnackWith(messenger, message: msg, kind: _SnackKind.error);
      return false;
    } catch (e) {
      _showModernSnackWith(
        messenger,
        message: 'Erreur réseau : $e',
        kind: _SnackKind.error,
      );
      return false;
    }
  }


  String _resolveImg(String? u) {
    if (u == null) return '';
    var url = u.trim();
    if (url.isEmpty) return '';

    url = url.replaceFirst(
      'http://10.0.2.2:8000/',
      'http://10.0.2.2/smartkids-backend/public/',
    );
    url = url.replaceFirst(
      'http://localhost:8000/',
      'http://10.0.2.2/smartkids-backend/public/',
    );

    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (url.startsWith('/')) {
      return 'http://10.0.2.2/smartkids-backend/public$url';
    }
    return 'http://10.0.2.2/smartkids-backend/public/$url';
  }

  void _showModernSnackWith(
      ScaffoldMessengerState messenger, {
        required String message,
        required _SnackKind kind,
      }) {
    messenger.clearSnackBars();

    IconData icon;
    Color bg;

    switch (kind) {
      case _SnackKind.success:
        icon = Icons.check_circle_rounded;
        bg = AppColors.mint;
        break;
      case _SnackKind.info:
        icon = Icons.info_rounded;
        bg = AppColors.lavender;
        break;
      case _SnackKind.error:
        icon = Icons.error_rounded;
        bg = AppColors.pink;
        break;
    }

    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: Colors.transparent,
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x22000000),
                blurRadius: 14,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _participerGratuit(int activiteId, int enfantId) async {
    setState(() => _submitting = true);

    try {
      final uri = Uri.parse(_actParticiperUrl(activiteId));

      final headers = {
        ...ApiConfig.headers,
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

      final body = jsonEncode({'enfant_id': enfantId});

      final r = await http.post(uri, headers: headers, body: body);

      if (!mounted) return;

      // ✅ capture AVANT pop (important)
      final messenger = ScaffoldMessenger.of(context);

      if (r.statusCode == 201 || r.statusCode == 200) {
        // 1) fermer la sheet
        Navigator.pop(context, true);

        // 2) afficher après fermeture
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showModernSnackWith(
            messenger,
            message: 'Participation enregistrée ✨',
            kind: _SnackKind.success,
          );
        });
        return;
      }

      // Erreurs API
      String msg = 'Erreur (${r.statusCode})';
      try {
        final j = jsonDecode(utf8.decode(r.bodyBytes));
        if (j is Map) {
          msg = (j['message'] ?? j['error'] ?? msg).toString();
        }
      } catch (_) {}

      final lower = msg.toLowerCase();
      final already = lower.contains('déjà') ||
          lower.contains('deja') ||
          lower.contains('already') ||
          lower.contains('inscrit') ||
          lower.contains('existe');

      if (already) {
        // fermer aussi puis message info
        Navigator.pop(context, false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showModernSnackWith(
            messenger,
            message: 'Déjà inscrit(e) à cette activité ',
            kind: _SnackKind.info,
          );
        });
        return;
      }

      // autres erreurs: on garde la sheet ouverte
      _showModernSnackWith(
        messenger,
        message: msg,
        kind: _SnackKind.error,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    final price = _priceAsDouble(item.prix);
    final hasPrice = price > 0;

    final rawDate = (item.dateActivite ?? '').trim();
    final date = rawDate.isEmpty ? '' : _cleanIsoDate(rawDate);
    final time = (item.time ?? '').trim();

    final imgUrl = _resolveImg(item.imageUrl);
    final hasImage = imgUrl.isNotEmpty;

    final activiteId = _idAsInt(item.id);

    final titleStyle = GoogleFonts.outfit(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      color: Colors.black,
      height: 1.15,
    );

    final metaStyle = GoogleFonts.outfit(
      fontSize: 13.5,
      fontWeight: FontWeight.w400,
      color: AppColors.textMuted,
    );

    final descStyle = GoogleFonts.outfit(
      fontSize: 14.5,
      fontWeight: FontWeight.w400,
      color: const Color(0xCC000000),
      height: 1.35,
    );

    final priceStyle = GoogleFonts.outfit(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: AppColors.pink,
    );

    return DraggableScrollableSheet(
      initialChildSize: 0.62,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(28),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 20,
                offset: Offset(0, -6),
              ),
            ],
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFE7E7EE),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          'Details',
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hasImage) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: AspectRatio(
                            aspectRatio: 16 / 10,
                            child: Image.network(
                              imgUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: AppColors.fieldFill,
                                alignment: Alignment.center,
                                child: const Icon(Icons.image_rounded, size: 34, color: Colors.black26),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Row(
                        children: [
                          _Dot(AppColors.pink.withOpacity(0.75)),
                          const SizedBox(width: 8),
                          _Dot(AppColors.yellow.withOpacity(0.85)),
                          const SizedBox(width: 8),
                          _Dot(AppColors.mint.withOpacity(0.85)),
                          const SizedBox(width: 8),
                          _Dot(AppColors.lavender.withOpacity(0.75)),
                          const SizedBox(width: 12),
                          Text('+ 40 students', style: metaStyle),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(item.nom, style: titleStyle),
                      const SizedBox(height: 8),
                      if (date.isNotEmpty || time.isNotEmpty)
                        Text(
                          [date, time].where((s) => s.trim().isNotEmpty).join(' • '),
                          style: metaStyle,
                        ),
                      const SizedBox(height: 10),
                      if ((item.description ?? '').trim().isNotEmpty)
                        Text(item.description!.trim(), style: descStyle),
                      const SizedBox(height: 12),
                      if (hasPrice)
                        Text(
                          '${price.toStringAsFixed(price % 1 == 0 ? 0 : 3)} DT',
                          style: priceStyle,
                        ),
                      const SizedBox(height: 90),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.pink,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      elevation: 0,
                    ),
                    onPressed: _submitting
                        ? null
                        : () async {
                      final enfantId = widget.enfantId;
                      final messenger = ScaffoldMessenger.of(context);

                      if (enfantId == null) {
                        _showModernSnackWith(
                          messenger,
                          message: "Choisis d'abord l'enfant 👶",
                          kind: _SnackKind.info,
                        );
                        return;
                      }

                      if (activiteId <= 0) {
                        _showModernSnackWith(
                          messenger,
                          message: "Activité invalide.",
                          kind: _SnackKind.error,
                        );
                        return;
                      }

                      // ✅ GRATUIT
                      if (!hasPrice) {
                        await _participerGratuit(activiteId, enfantId);
                        return;
                      }

                      // ✅ PAYANT
                      final quoteUrl = _actQuoteUrl(activiteId, enfantId);
                      final confirmUrl = _actConfirmUrl(activiteId, enfantId);

// 1) Pre-check
                      final ok = await _precheckBeforePayment(
                        quoteUrl: quoteUrl,
                        messenger: messenger,
                      );
                      if (!ok) return;

// 2) Ouvrir PaymentScreen seulement si ok
                      final paid = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => PaymentScreen(
                            quoteUrl: quoteUrl,
                            confirmUrl: confirmUrl,
                          ),
                        ),
                      );


                      if (!mounted) return;

                      if (paid == true) {
                        Navigator.pop(context, true);
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          _showModernSnackWith(
                            messenger,
                            message: 'Paiement confirmé ! Participation enregistrée ',
                            kind: _SnackKind.success,
                          );
                        });
                      } else if (paid == false) {
                        _showModernSnackWith(
                          messenger,
                          message: 'Paiement non complété.',
                          kind: _SnackKind.error,
                        );
                      }
// ⚠️ paid == null => utilisateur a juste “back”, tu peux ne rien afficher


                    },
                    child: _submitting
                        ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : Text(
                      'Participer',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  const _Dot(this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
