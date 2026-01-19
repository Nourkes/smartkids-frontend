import 'package:flutter/material.dart';
import '../../services/inscription_api.dart';
import '../../models/inscription.dart';
import '../../theme/app_colors.dart';
import '../../widgets/admin_top_bar.dart';
import 'inscription_details_page.dart';

class AdminInscriptionsPage extends StatefulWidget {
  const AdminInscriptionsPage({super.key});
  static const String route = '/admin/inscriptions';

  @override
  State<AdminInscriptionsPage> createState() =>
      _AdminInscriptionsPageState();
}

class _AdminInscriptionsPageState
    extends State<AdminInscriptionsPage> {
  late Future<List<Inscription>> _future;

  @override
  void initState() {
    super.initState();
    _future = InscriptionApi().fetchInscriptions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AdminTopBar(
        title: 'Inscription',
      ),
      body: FutureBuilder<List<Inscription>>(
        future: _future,
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Text(
                snap.error.toString(),
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            );
          }

          final inscriptions = snap.data!;
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: inscriptions.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final ins = inscriptions[i];

              final dateOnly =
                  ins.dateInscription?.split('T').first ?? '—';

              final statutLabel = ins.statut.isNotEmpty
                  ? ins.statut[0].toUpperCase() +
                  ins.statut.substring(1)
                  : '';

              Color borderColor;

              switch (ins.statut.toLowerCase()) {
                case 'accepted':
                case 'accepté':
                  borderColor = AppColors.mint;
                  break;

                case 'pending':
                case 'en attente':
                  borderColor = AppColors.lavender;
                  break;

                case 'rejected':
                case 'rejeté':
                case 'overdue':
                  borderColor = AppColors.pink;
                  break;

                case 'waiting':
                  borderColor = AppColors.yellow; // ✅ JAUNE (plus de noir)
                  break;

                default:
                  borderColor = AppColors.divider;
              }
              final statusTextColor = _statusText(ins.statut);
              final statusBgColor = _statusBg(ins.statut);

              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InscriptionDetailsPage(
                        inscriptionId: ins.id,
                      ),
                    ),
                  );
                  setState(() {
                    _future =
                        InscriptionApi().fetchInscriptions();
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: borderColor, // ✅ grande box
                      width: 1.6,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.shadow,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      /// ⬅️ GAUCHE : Nom + date
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${ins.enfantNom} ${ins.enfantPrenom ?? ''}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              dateOnly,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),

                      /// ➡️ DROITE : Statut + chevron
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: statusBgColor,
                              borderRadius:
                              BorderRadius.circular(15),
                              // ❌ aucune bordure ici
                            ),
                            child: Text(
                              statutLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: statusTextColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.chevron_right,
                            color:
                            statusTextColor, // ✅ même couleur
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ===== Helpers statut (UI only) =====

  Color _statusBg(String s) {
    switch (s.toLowerCase()) {
      case 'accepted':
      case 'accepté':
      case 'returned':
        return AppColors.mint.withOpacity(0.25);

      case 'waiting':
        return AppColors.yellow.withOpacity(0.4);

      case 'pending':
      case 'en attente':
        return AppColors.lavender.withOpacity(0.25);

      case 'rejected':
      case 'rejeté':
      case 'overdue':
        return AppColors.pink.withOpacity(0.25);

      default:
        return AppColors.fieldFill;
    }
  }

  Color _statusText(String s) {
    switch (s.toLowerCase()) {
      case 'accepted':
      case 'accepté':
        return AppColors.mint;      // ✅ couleur réelle

      case 'pending':
      case 'en attente':
        return AppColors.lavender; // ✅ couleur réelle

      case 'rejected':
      case 'rejeté':
      case 'overdue':
        return AppColors.pink;     // ✅ couleur réelle

      case 'waiting':
        return Colors.black;    // ✅ couleur réelle

      default:
        return AppColors.textMuted;
    }
  }

}
