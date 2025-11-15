// activites_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/activite.dart';
import '../services/activites_api.dart';
import 'activitiesdetails.dart'; // ⬅️ NOUVEAU import

/// Couleurs
const kPink20   = Color(0x33FF8383);
const kPurple20 = Color(0x33A19AD3);
const kYellow20 = Color(0x33FFF574);
const kMint100  = Color(0xFFA1D6CB);
const kBlack59  = Color(0x96000000);

const kRadius = 20.0;
const kShadow = [
  BoxShadow(color: Color(0x1A000000), blurRadius: 16, offset: Offset(0, 6)),
];

class ActivitesPage extends StatefulWidget {
  const ActivitesPage({super.key});
  static const route = '/activites';

  @override
  State<ActivitesPage> createState() => _ActivitesPageState();
}

class _ActivitesPageState extends State<ActivitesPage> {
  Future<List<Activite>>? _future;

  @override
  void initState() {
    super.initState();
    _future = ActivitesApi.list();
  }

  @override
  Widget build(BuildContext context) {
    const pad = 24.0;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F9),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: pad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 22),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(height: 8),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: 'Little ',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600, fontSize: 24, height: 1.25, color: Colors.black,
                      ),
                    ),
                    TextSpan(
                      text: 'steps',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600, fontSize: 24, height: 1.25, color: Color(0xFFA19AD3),
                      ),
                    ),
                    TextSpan(
                      text: ',\nbig updates — for you',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600, fontSize: 24, height: 1.25, color: Colors.black,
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
                      return Center(
                        child: Text('Erreur: ${snap.error}', style: GoogleFonts.outfit(fontSize: 13)),
                      );
                    }
                    final items = snap.data ?? [];
                    if (items.isEmpty) {
                      return Center(
                        child: Text('Aucune activité', style: GoogleFonts.outfit(fontSize: 13, color: kBlack59)),
                      );
                    }
                    return MasonryGridView.count(
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      padding: const EdgeInsets.only(bottom: 24),
                      itemCount: items.length,
                      itemBuilder: (_, i) => _ActiviteCard(
                        item: items[i],
                        onTap: () => _openDetails(items[i]), // ⬅️ Ouvre la page détails
                      ),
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

  void _openDetails(Activite a) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ActivitiesDetails(item: a)),
    );
  }
}

class _ActiviteCard extends StatelessWidget {
  final Activite item;
  final VoidCallback? onTap;
  const _ActiviteCard({required this.item, this.onTap});

  Color _bg() {
    final t = (item.type ?? '').toLowerCase();
    if (t.contains('meet')) return kPurple20;
    if (t.contains('notice') || t.contains('photo')) return kYellow20;
    if (t.contains('cta') || t.contains('more')) return kMint100;
    return kPink20;
  }

  @override
  Widget build(BuildContext context) {
    final bg = _bg();
    final isCTA = (item.type ?? '').toLowerCase().contains('cta');

    return InkWell(
      borderRadius: BorderRadius.circular(kRadius),
      onTap: onTap,
      child: Container(
        height: item.tileHeight,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(kRadius),
          boxShadow: kShadow,
        ),
        padding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nom,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w600, height: 1.25, color: Colors.black,
                  ),
                ),
                const SizedBox(height: 6),
                if (item.dateActivite != null)
                  Text(
                    item.dateActivite!,
                    style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w400, color: kBlack59, height: 1.2),
                  ),
                if (item.time != null)
                  Text(
                    item.time!,
                    style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w400, color: kBlack59, height: 1.2),
                  ),
                const Spacer(),
                if (!isCTA)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Voir les détails',
                        style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFFF8383),
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFFFF8383)),
                    ],
                  )
                else ...[
                  Text('Click to\nview more',
                      style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black, height: 1.1)),
                  const SizedBox(height: 4),
                  Text('+5 activities', style: GoogleFonts.outfit(fontSize: 13, color: kBlack59)),
                ],
              ],
            ),
            if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    item.imageUrl!, width: 88, height: 88, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(),
                  ),
                ),
              ),
            if (item.prix != null && item.prix!.isNotEmpty)
              Positioned(
                right: 0, top: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(999),
                    boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 8, offset: Offset(0, 2))],
                  ),
                  child: Text(
                    item.prix!, style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black),
                  ),
                ),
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
    final heights = [252.0, 115.0, 132.0, 252.0, 132.0, 115.0];
    return MasonryGridView.count(
      crossAxisCount: 2,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      itemCount: heights.length,
      itemBuilder: (_, i) => Container(
        height: heights[i],
        decoration: BoxDecoration(
          color: Colors.black12, borderRadius: BorderRadius.circular(kRadius),
        ),
      ),
    );
  }
}
