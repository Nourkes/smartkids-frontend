import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';

import '../../models/activite.dart';
import '../../services/activites_api.dart';
import '../../theme/app_colors.dart';
import '../../config/api_config.dart';

// ➕ page création / édition
import '../utils/ui_snackbar.dart';
import 'event_create_page.dart';

// ====== STYLES ======

final Color pink20 = AppColors.pink.withOpacity(0.20);
final Color mint20 = AppColors.mint.withOpacity(0.20);
final Color lavender20 = AppColors.lavender.withOpacity(0.20);
final Color yellow20 = AppColors.yellow.withOpacity(0.20);

const kRadius = 26.0;
const kShadow = [
  BoxShadow(
    color: Color(0x12000000),
    blurRadius: 4,
    offset: Offset(0, 2),
  ),
];

// ====== PAGE ADMIN ======

class ActivitesAdminPage extends StatefulWidget {
  const ActivitesAdminPage({super.key});
  static const route = '/admin/activites';

  @override
  State<ActivitesAdminPage> createState() => _ActivitesAdminPageState();
}

class _ActivitesAdminPageState extends State<ActivitesAdminPage> {
  Future<List<Activite>>? _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _future = ActivitesApi.list(scope: 'admin');
    });
  }

  Future<void> _deleteActivity(int id) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/admin/activites/$id');
    final r = await http.delete(uri, headers: ApiConfig.headers);

    if (!mounted) return;

    if (r.statusCode == 200 || r.statusCode == 204) {
      _reload();

      showAppSnackBar(
        context,
        message: 'Activité supprimée',
        color: AppColors.pink,
        icon: Icons.delete_rounded,
      );
    } else {
      showAppSnackBar(
        context,
        message: 'Erreur lors de la suppression',
        color: Colors.redAccent,
        icon: Icons.error_rounded,
      );
    }

  }

  @override
  Widget build(BuildContext context) {
    const pad = 24.0;

    return Scaffold(
      backgroundColor: Colors.white,

      // ➕ AJOUTER
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.pink,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () async {
          final ok = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const EventCreatePage()),
          );
          if (ok == true) _reload();
        },
      ),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),

              // ⬅️ BACK
              SizedBox(
                height: 56, // ✅ même hauteur qu’un AppBar
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    IconButton(
                      splashRadius: 22,
                      icon: const Icon(
                        Icons.chevron_left_rounded,
                        size: 28,
                        color: AppColors.pink,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),

                    const SizedBox(width: 8),

                    Text(
                      'Gérer Activités',
                      style: TextStyle(
                        fontSize: 20,           // ✅ même taille que AdminTopBar
                        fontWeight: FontWeight.w600,
                        color: AppColors.pink,
                      ),
                    ),
                  ],
                ),
              ),


              const SizedBox(height: 16),

              Expanded(
                child: FutureBuilder<List<Activite>>(
                  future: _future,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const _Skeleton();
                    }

                    if (snap.hasError) {
                      return const Center(child: Text('Erreur chargement'));
                    }

                    final items = snap.data ?? [];
                    if (items.isEmpty) {
                      return const Center(child: Text('Aucune activité'));
                    }

                    return MasonryGridView.count(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      padding: const EdgeInsets.only(bottom: 100),
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final a = items[i];

                        return _AdminActiviteCard(
                          item: a,
                          index: i,

                          // ✏️ EDIT
                          onEdit: () async {
                            final ok = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => EventCreatePage(
                                  activiteId: a.id, // ✅ C’EST ÇA QUI MANQUAIT
                                ),
                              ),
                            );

                            if (ok == true && mounted) {
                              _reload();
                            }
                          },


                          // 🗑️ DELETE
                          onDelete: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                backgroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                                contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                                actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),

                                title: Text(
                                  'Supprimer',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.pink,
                                  ),
                                ),

                                content: Text(
                                  'Voulez-vous vraiment supprimer cette activité ?',
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                                ),

                                actions: [
                                  // ❌ ANNULER
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, false),
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.lavender,
                                      textStyle: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    child: const Text('Annuler'),
                                  ),

                                  // 🗑️ SUPPRIMER
                                  ElevatedButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.pink,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                      textStyle: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    child: const Text('Supprimer'),
                                  ),
                                ],
                              ),
                            );

                            if (ok == true) {
                              await _deleteActivity(a.id!);
                            }
                          },

                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ====== CARD ADMIN ======

class _AdminActiviteCard extends StatelessWidget {
  final Activite item;
  final int index;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AdminActiviteCard({
    required this.item,
    required this.index,
    required this.onEdit,
    required this.onDelete,
  });

  Color _bg() {
    final palette = [pink20, lavender20, yellow20, mint20];
    return palette[index % palette.length];
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final d = DateTime.tryParse(iso);
    if (d == null) return '';
    return DateFormat('dd MMM yyyy').format(d);
  }

  String _formatHour(String? h) {
    if (h == null || h.isEmpty) return '';
    return h.length >= 5 ? h.substring(0, 5) : h;
  }

  String _formatTime(String? start, String? end) {
    if (start == null || end == null) return '';
    return '${_formatHour(start)} – ${_formatHour(end)}';
  }

  String _resolveImg(String? u) {
    if (u == null || u.trim().isEmpty) return '';

    var url = u.trim();
    url = url.replaceFirst(
      'http://10.0.2.2:8000/',
      'http://10.0.2.2/smartkids-backend/public/',
    );

    if (url.startsWith('http')) return url;
    if (url.startsWith('/')) {
      return 'http://10.0.2.2/smartkids-backend/public$url';
    }
    return 'http://10.0.2.2/smartkids-backend/public/$url';
  }

  @override
  Widget build(BuildContext context) {
    final img = _resolveImg(item.imageUrl);
    final showImg = img.isNotEmpty;
    final price = item.prix?.trim();

    return Container(
      height: showImg ? 290 : 220,
      decoration: BoxDecoration(
        color: _bg(),
        borderRadius: BorderRadius.circular(kRadius),
        boxShadow: kShadow,
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // TITRE + PRIX
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.nom,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (price != null && price.isNotEmpty)
                Text(
                  '$price DT',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.pink,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 6),

          Text(
            _formatDate(item.dateActivite),
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),

          if (item.heureDebut != null && item.heureFin != null)
            Text(
              _formatTime(item.heureDebut, item.heureFin),
              style: GoogleFonts.outfit(
                fontSize: 13,
                color: AppColors.textMuted,
              ),
            ),

          if (showImg) ...[
            const SizedBox(height: 10),
            Expanded(
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    img,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                    const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ] else
            const Spacer(),

          Align(
            alignment: Alignment.bottomRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(20),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.edit_rounded,
                      size: 18,
                      color: AppColors.lavender,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                InkWell(
                  onTap: onDelete,
                  borderRadius: BorderRadius.circular(20),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppColors.pink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ====== SKELETON ======

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final heights = [250.0, 180.0, 180.0, 250.0];
    return MasonryGridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      itemCount: heights.length,
      itemBuilder: (_, i) => Container(
        height: heights[i],
        decoration: BoxDecoration(
          color: Colors.black12,
          borderRadius: BorderRadius.circular(kRadius),
        ),
      ),
    );
  }
}
