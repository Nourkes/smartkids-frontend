// lib/screens/activites_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/child_min.dart';
import '../widgets/child_picker_sheet.dart';
import '../models/activite.dart';
import '../services/activites_api.dart';
import 'activitiesdetails.dart';
import '../theme/app_colors.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/child_min.dart';
import '../config/api_config.dart';


final Color pink20 = AppColors.pink.withOpacity(0.20);
final Color mint20 = AppColors.mint.withOpacity(0.20);
final Color lavender20 = AppColors.lavender.withOpacity(0.20);
final Color yellow20 = AppColors.yellow.withOpacity(0.20);
const kRadius = 26.0;
const kShadow = [
  BoxShadow(
    color: Color(0x12000000), // plus transparent
    blurRadius: 4,            // ↓ flou
    offset: Offset(0, 2),     // ↓ hauteur
  ),
];


class ActivitesPage extends StatefulWidget {
  const ActivitesPage({super.key});
  static const route = '/activites';

  @override
  State<ActivitesPage> createState() => _ActivitesPageState();
}

class _ActivitesPageState extends State<ActivitesPage> {
  final http.Client _http = http.Client();
  Future<List<Activite>>? _future;


  List<ChildMin> _children = [];
  ChildMin? _currentChild;

  bool _loadingChildren = true;


  @override
  void initState() {
    super.initState();
    _future = ActivitesApi.list();
    _bootstrapChildren();
  }
  Future<void> _bootstrapChildren() async {
    try {
      final kids = await _fetchChildren();
      if (!mounted) return;

      setState(() {
        _children = kids;
        _currentChild = _children.isNotEmpty ? _children.first : null;
        _loadingChildren = false;
      });

      // ✅ init store global (celui utilisé par Participer)

    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingChildren = false);
      debugPrint('bootstrapChildren error: $e');
    }
  }

  Future<List<ChildMin>> _fetchChildren() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/parent/enfants');
    final r = await _http.get(uri, headers: ApiConfig.headers);

    if (r.statusCode != 200) {
      throw 'HTTP ${r.statusCode} /parent/enfants';
    }

    final body = jsonDecode(utf8.decode(r.bodyBytes));
    final list =
    (body is Map && body['data'] is List) ? body['data'] as List : body as List;

    return list.map((e) => ChildMin.fromAny(e)).toList();
  }


  @override
  Widget build(BuildContext context) {
    const pad = 24.0;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.chevron_left_rounded, // ✅ même chevron
                      size: 30,
                      color: AppColors.pink,      // ✅ rose
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),


              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'Little ',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 24,
                        height: 1.25,
                        color: Colors.black,
                      ),
                    ),
                    TextSpan(
                      text: 'steps',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 24,
                        height: 1.25,
                        color: AppColors.lavender,
                      ),
                    ),
                    TextSpan(
                      text: ',\nbig updates — for you',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 24,
                        height: 1.25,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              InkWell(
                  onTap: _children.isEmpty
                      ? null
                      : () async {
                    final picked = await showChildPickerBottomSheet(
                      context: context,
                      children: _children,
                      selectedId: _currentChild?.id,
                    );

                    if (picked == null) return;

                    // ✅ 1) UI locale (nom affiché dans la page)
                    setState(() => _currentChild = picked);

                    // ✅ 2) store global (celui que "Participer" utilise)

                  },

                borderRadius: BorderRadius.circular(10),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/icons/enfant.png',
                      width: 24,
                      height: 24,
                      color: AppColors.lavender,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        (_currentChild?.name ?? 'Choisir un enfant').trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 24,
                      color: AppColors.lavender,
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
                      return Center(
                        child: Text(
                          'Erreur: ${snap.error}',
                          style: GoogleFonts.outfit(fontSize: 13),
                        ),
                      );
                    }

                    final items = snap.data ?? [];
                    if (items.isEmpty) {
                      return Center(
                        child: Text(
                          'Aucune activité',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      );
                    }

                    return MasonryGridView.count(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final a = items[i];
                        final isCTA =
                        (a.type ?? '').toLowerCase().contains('cta');

                        return _ActiviteCard(
                          item: a,
                          index: i,
                          onTap: () async {
                            if (!isCTA) {
                              final ok = await showModalBottomSheet<bool>(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (_) => ActivitiesDetailsSheet(
                                  item: a,
                                  enfantId: _currentChild?.id,
                                ),
                              );

                              if (ok == true && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Participation enregistrée.')),
                                );
                              }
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

class _ActiviteCard extends StatelessWidget {
  final Activite item;
  final int index;
  final VoidCallback? onTap;

  const _ActiviteCard({
    required this.item,
    required this.index,
    this.onTap,
  });

  bool _isCTA() => (item.type ?? '').toLowerCase().contains('cta');

  String _cleanIsoDate(String s) {
    final v = s.trim();
    if (v.isEmpty) return v;
    if (v.contains('T')) return v.split('T').first;
    return v;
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

  String _formatPrice(String raw) {
    var p = raw.trim();
    if (p.isEmpty) return '';
    final onlyDigits = RegExp(r'^\d+(\.\d+)?$').hasMatch(p);
    if (onlyDigits) return '$p DT';
    return p;
  }

  Color _cardBg(bool isCTA) {
    if (isCTA) return AppColors.mint.withOpacity(0.85); // CTA garde comme ça

    final t = (item.type ?? '').toLowerCase();
    if (t.contains('meet')) return lavender20;
    if (t.contains('photo') || t.contains('notice')) return yellow20;

    final palette = <Color>[
      pink20,
      lavender20,
      yellow20,
      mint20,
    ];
    return palette[index % palette.length];
  }


  @override
  Widget build(BuildContext context) {
    final isCTA = _isCTA();

    final date = item.dateActivite == null ? null : _cleanIsoDate(item.dateActivite!);
    final price = _formatPrice(item.prix ?? '');
    final showPrice = price.isNotEmpty;

    final img = _resolveImg(item.imageUrl);
    final showImg = img.isNotEmpty && !isCTA;

    final double height = isCTA ? 160.0 : (showImg ? 270.0 : 155.0);
    final bg = _cardBg(isCTA);

    final bool centerText = !showImg && (item.nom.length <= 18);

    // ✅ Styles demandés
    final titleStyle = GoogleFonts.outfit(
      fontSize: 16,
      fontWeight: FontWeight.w600, // SemiBold
      color: Colors.black,
      height: 1.15,
    );

    final priceStyle = GoogleFonts.outfit(
      fontSize: 13,
      fontWeight: FontWeight.w600, // SemiBold
      color: AppColors.pink,
    );

    final dateStyle = GoogleFonts.outfit(
      fontSize: 13.5,
      fontWeight: FontWeight.w400, // Regular
      color: AppColors.textMuted,
    );

    final participateStyle = GoogleFonts.outfit(
      fontSize: 14,
      fontWeight: FontWeight.w600, // SemiBold
      color: AppColors.pink,
    );

    return InkWell(
      borderRadius: BorderRadius.circular(kRadius),
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(kRadius),
          boxShadow: kShadow,
        ),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Stack(
          children: [
            if (showPrice)
              Positioned(
                right: 0,
                top: 0,
                child: Text(price, style: priceStyle),
              ),

            Column(
              crossAxisAlignment:
              centerText ? CrossAxisAlignment.center : CrossAxisAlignment.start,
              children: [
                Text(
                  item.nom,
                  textAlign: centerText ? TextAlign.center : TextAlign.start,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle,
                ),

                const SizedBox(height: 8),

                if (!isCTA) ...[
                  if (date != null)
                    Text(
                      date,
                      textAlign: centerText ? TextAlign.center : TextAlign.start,
                      style: dateStyle,
                    ),
                  if (item.time != null)
                    Text(
                      item.time!,
                      textAlign: centerText ? TextAlign.center : TextAlign.start,
                      style: dateStyle,
                    ),
                ],

                // ✅ PHOTO SANS CADRE (pas de container/padding)
                if (showImg) ...[
                  const SizedBox(height: 12),
                  Expanded(
                    child: Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          img,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ] else ...[
                  const SizedBox(height: 10),
                ],

                if (!isCTA)
                  Align(
                    alignment: Alignment.center,
                    child: Text('Participate', style: participateStyle),
                  ),

                if (isCTA) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Click to\nview more',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w600, // SemiBold
                      color: Colors.white,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '+5 activities',
                    style: GoogleFonts.outfit(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400, // Regular ok ici
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    final heights = [270.0, 155.0, 155.0, 270.0, 155.0, 160.0];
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
