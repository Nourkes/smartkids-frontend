import 'package:flutter/material.dart';
import '../../models/classe.dart';
import '../../services/classe_api.dart';

/* ==================== COULEURS ==================== */

class _AppColors {
  static const pink = Color(0xFFFF8383);
  static const yellow = Color(0xFFFFFF74);
  static const mint = Color(0xFFA1D6CB);
  static const lavender = Color(0xFFA19AD3);
  static const stroke = Color(0xFFE1E1E1);
}

/// BottomSheet qui retourne l'ID de la classe sélectionnée
Future<int?> showSelectClasseSheet(
    BuildContext context,
    int niveauSouhaite,
    ) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) {
      return Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ===== Handle =====
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 12),

            // ===== Titre =====
            const Text(
              'Sélectionner une classe',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: _AppColors.lavender,
              ),
            ),
            const SizedBox(height: 16),

            // ===== Liste =====
            FutureBuilder<List<Classe>>(
              future: ClasseApi().fetchClassesByNiveau(niveauSouhaite),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Erreur : ${snapshot.error}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  );
                }

                final classes = snapshot.data ?? [];

                if (classes.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Aucune classe disponible pour ce niveau',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  itemCount: classes.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final c = classes[i];

                    // ⚠️ places restantes (si le backend l’envoie)
                    final int? placesDisponibles =
                        (c as dynamic).placesDisponibles ??
                            (c as dynamic).places_restantes;

                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.pop(context, c.id),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _AppColors.stroke),
                        ),
                        child: Row(
                          children: [
                            // ===== Infos =====
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.nom ?? 'Classe',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Capacité max : ${c.capaciteMax ?? '-'}',
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // ===== Badge places restantes =====
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: _AppColors.mint.withOpacity(.25),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                placesDisponibles != null
                                    ? '$placesDisponibles places'
                                    : '—',
                                style: const TextStyle(
                                  color: _AppColors.mint,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),

                            const SizedBox(width: 8),
                            const Icon(
                              Icons.chevron_right,
                              color: _AppColors.lavender,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      );
    },
  );
}
