// lib/screens/activitiesdetails.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/activite.dart';
import '../config/api_config.dart';
import 'payment/payment_screen.dart';
import '../state/selected_child_store.dart';

const kBlack59 = Color(0x96000000);

// Helpers: endpoints activité
String _actQuoteUrl(int activiteId, int enfantId) =>
    '${ApiConfig.baseUrl}/parent/activites/$activiteId/payment/quote?enfant_id=$enfantId';

String _actConfirmUrl(int activiteId, int enfantId) =>
    '${ApiConfig.baseUrl}/parent/activites/$activiteId/payment/confirm?enfant_id=$enfantId';

class ActivitiesDetails extends StatelessWidget {
  final Activite item;
  const ActivitiesDetails({super.key, required this.item});

  double _priceAsDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v.trim()) ?? 0;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final price = _priceAsDouble(item.prix);
    final hasPrice = price > 0;
    final hasImage = (item.imageUrl ?? '').isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F9),
      appBar: AppBar(
        title: Text('Détails', style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.nom, style: GoogleFonts.outfit(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              if ((item.dateActivite ?? '').isNotEmpty || (item.time ?? '').isNotEmpty)
                Text(
                  [item.dateActivite ?? '', item.time ?? ''].where((s) => s.isNotEmpty).join(' • '),
                  style: GoogleFonts.outfit(fontSize: 13, color: kBlack59),
                ),
              const SizedBox(height: 12),

              if (hasImage)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    item.imageUrl!,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(),
                  ),
                ),

              const SizedBox(height: 16),
              if ((item.description ?? '').trim().isNotEmpty)
                Text(item.description!, style: GoogleFonts.outfit(fontSize: 15, height: 1.4)),

              const SizedBox(height: 16),
              Row(
                children: [
                  if (hasPrice)
                    Chip(
                      label: Text(
                        'Prix: ${price.toStringAsFixed(price % 1 == 0 ? 0 : 3)} DT',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                      ),
                    ),
                  const Spacer(),
                  FilledButton(
                    child: const Text('Participer'),
                    onPressed: () {
                      final selected = context.read<SelectedChildStore>().current;
                      if (selected == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Choisissez d'abord l'enfant.")),
                        );
                        return;
                      }

                      // 🔍 DEBUG CRITIQUE
                      print('════════════════════════════════════════');
                      print('🧒 Enfant sélectionné:');
                      print('   - ID: ${selected.id}');
                      print('   - Label: ${selected.label}');
                      print('════════════════════════════════════════');

                      if (hasPrice) {
                        final quoteUrl   = _actQuoteUrl(item.id, selected.id);
                        final confirmUrl = _actConfirmUrl(item.id, selected.id);

                        // 🔍 DEBUG CRITIQUE - Afficher les URLs complètes
                        print('🔗 URLs générées:');
                        print('   Quote:   $quoteUrl');
                        print('   Confirm: $confirmUrl');
                        print('════════════════════════════════════════');

                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PaymentScreen(
                              quoteUrl: quoteUrl,
                              confirmUrl: confirmUrl,
                            ),
                          ),
                        );
                        return;
                      }

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Participation enregistrée.')),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
