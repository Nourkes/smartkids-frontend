// lib/screens/smartkids_home.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SmartKidsHome extends StatefulWidget {
  const SmartKidsHome({super.key});
  static const String route = '/smartkids_home';

  @override
  State<SmartKidsHome> createState() => _SmartKidsHomeState();
}

class _SmartKidsHomeState extends State<SmartKidsHome> {
  // Palette
  static const kPink   = Color(0xFFFF8383); // FF8383
  static const kPurple = Color(0xFFA19AD3); // A19AD3
  static const kGrey   = Color(0xFFE1E1E1); // E1E1E1
  static const kTeal   = Color(0xFFA1D6CB); // A1D6CB

  int selectedFeature = 0;
  int selectedService = 1;
  int selectedTeam    = 0;

  // --------- Données ----------
  final _features = const [
    ('Educational activities',
    'Gérer les activités pédagogiques\ndes enfants sur Smart Kids',
    'assets/icons/features/menu_book.png'),
    ('Gestion administrative',
    'Caisse, paiement, reçus, etc.\nSmart Kids',
    'assets/icons/features/admin_panel_settings.png'),
    ('Hygiène & nutrition',
    'Informer et responsabiliser les\nparents via l’app',
    'assets/icons/features/clean_hands.png'),
    ('Santé de l’enfant',
    'Suivez le dossier médical et\naccompagnez le parent',
    'assets/icons/features/child_care.png'),
  ];

  final _services = const [
    ('Gestion de\nclasse', 'assets/icons/services/ABC.png'),
    ('Cantine', 'assets/icons/services/cantine.png'),
    ('Live cam\nclasse', 'assets/icons/services/livecam.png'),
    ('Messagerie', 'assets/icons/services/messagerie.png'),
  ];

  final _team = const [
    ('Nour Keskes', 'Administrative', 'assets/icons/team/person.png'),
    ('Yassine Ben Ali', 'Pédagogique', 'assets/icons/team/person.png'),
    ('Maya Trabelsi', 'Direction', 'assets/icons/team/person.png'),
  ];

  final _contacts = const [
    ('Write us', 'contact@smartkids.tn', 'assets/icons/contact/ChatsCircle.png'),
    ('Visitez nous', 'Avenue Nour, immeuble Keskes, Sfax', 'assets/icons/contact/MapPinSimpleArea.png'),
    ('Appelez-nous', '+216 22 000 000', 'assets/icons/contact/Phone.png'),
  ];

  // --------- Text styles ----------
  TextStyle get _secTitle     => GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w700);
  TextStyle get _featureTitle => GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w500);
  TextStyle get _featureSub   => GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w400, color: Colors.black.withOpacity(.65));
  TextStyle get _serviceTitle => GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w500);
  TextStyle _teamName(bool sel) => GoogleFonts.montserrat(fontSize: 17, fontWeight: FontWeight.w600, color: sel ? Colors.white : kPurple);
  TextStyle _teamRole(bool sel) => GoogleFonts.montserrat(fontSize: 12, fontWeight: FontWeight.w400, color: sel ? Colors.white : kPurple);

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _wordmark()),
            SliverToBoxAdapter(child: _aboutCard()),
            _sectionTitle('Our Features'),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 172,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: _features.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 16),
                  itemBuilder: (ctx, i) {
                    final isSel = i == selectedFeature;
                    return _FeatureBlob(
                      width: 180,
                      blobSize: const Size(80, 80),
                      title: _features[i].$1,
                      subtitle: _features[i].$2,
                      assetPath: _features[i].$3,
                      isSelected: isSel,
                      titleStyle: _featureTitle,
                      subtitleStyle: _featureSub,
                      onTap: () => setState(() => selectedFeature = i),
                    );
                  },
                ),
              ),
            ),
            _sectionTitle('Our Services'),
            // Cartes 139×142, icône + titre parfaitement centrés
            SliverToBoxAdapter(
              child: SizedBox(
                height: 162, // 142 + marges
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: _services.length,
                  itemBuilder: (ctx, i) {
                    final isSel = i == selectedService;
                    return Padding(
                      padding: EdgeInsets.only(right: i == _services.length - 1 ? 0 : 14),
                      child: _ServiceCard(
                        size: const Size(139, 142),
                        title: _services[i].$1,
                        assetPath: _services[i].$2,
                        isSelected: isSel,
                        titleStyle: _serviceTitle,
                        onTap: () => setState(() => selectedService = i),
                      ),
                    );
                  },
                ),
              ),
            ),
            _sectionTitle('Our Team'),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 100, // 66 + marges
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: _team.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (ctx, i) {
                    final isSel = i == selectedTeam;
                    return _TeamChip(
                      size: const Size(230, 66), // ← taille demandée
                      name: _team[i].$1,
                      role: _team[i].$2,
                      avatarPath: _team[i].$3,
                      isSelected: isSel,
                      nameStyle: _teamName(isSel),
                      roleStyle: _teamRole(isSel),
                      onTap: () => setState(() => selectedTeam = i),
                    );
                  },
                ),
              ),
            ),
            _sectionTitle('Contact us'),
            // Cartes 141×129 avec spacing horizontal = -50 (chevauchement)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 150,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: _contacts.length,
                  itemBuilder: (ctx, i) {
                    final card = _ContactCard(
                      size: const Size(141, 129), // ← taille demandée
                      title: _contacts[i].$1,
                      subtitle: _contacts[i].$2,
                      assetPath: _contacts[i].$3,
                    );
                    // décaler chaque carte (sauf la première) de -50px
                    if (i == 0) return card;
                    return Transform.translate(offset: const Offset(-50, 0), child: card);
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(child: SizedBox(height: w * 0.08)),
          ],
        ),
      ),
    );
  }

  // -------- Wordmark “SMART KIDS” --------
  Widget _wordmark() {
    const palette = [kPurple, kTeal, Color(0xFFFFD166), kPink];
    const text = 'SMART KIDS';
    final spans = <TextSpan>[];
    var i = 0;
    for (final ch in text.characters) {
      spans.add(ch == ' '
          ? const TextSpan(text: ' ')
          : TextSpan(
        text: ch,
        style: GoogleFonts.ribeye(fontSize: 28, color: palette[i++ % palette.length], letterSpacing: 2),
      ));
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Center(child: RichText(text: TextSpan(children: spans))),
    );
  }

  // -------- About card (A19AD3 63% + 29% + illustration) --------
  Widget _aboutCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: kGrey, width: 1),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 10, offset: const Offset(0, 6))],
        ),
        child: Stack(
          children: [
            // fond principal 63%
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: kPurple.withOpacity(.63),
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
            ),
            // accent vague 29%
            Positioned.fill(child: CustomPaint(painter: _AboutAccentPainter(color: kPurple.withOpacity(.29)))),
            // bulles douces 29%
            Positioned(right: 24, top: 18, child: _softBubble(16)),
            Positioned(right: 54, top: 34, child: _softBubble(10)),
            Positioned(right: 36, top: 58, child: _softBubble(8)),
            // contenu
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  // textes à gauche
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('About us',
                            style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                        const SizedBox(height: 8),
                        Text(
                          "SmartKids est ton meilleur choix pour apprendre, jouer et grandir chaque jour à la maternelle, entouré de tes amis et de tes éducateurs",
                          style: GoogleFonts.poppins(fontSize: 13, height: 1.25, color: Colors.white.withOpacity(.95)),
                          maxLines: 4,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // illustration à droite
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/illustrations/about_us.png', // ← chemin corrigé (singulier)
                      width: 158,
                      height: 107,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _softBubble(double d) => Container(
    width: d,
    height: d,
    decoration: BoxDecoration(color: kPurple.withOpacity(.29), shape: BoxShape.circle),
  );

  // -------- Titre de section --------
  SliverToBoxAdapter _sectionTitle(String text) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
        child: Text(text, style: _secTitle),
      ),
    );
  }
}

/* ======================= WIDGETS ======================= */

// Feature “blob” organique + textes centrés
class _FeatureBlob extends StatelessWidget {
  const _FeatureBlob({
    required this.width,
    required this.blobSize,
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.isSelected,
    required this.titleStyle,
    required this.subtitleStyle,
    required this.onTap,
  });

  final double width;
  final Size blobSize;
  final String title;
  final String subtitle;
  final String assetPath;
  final bool isSelected;
  final TextStyle titleStyle;
  final TextStyle subtitleStyle;
  final VoidCallback onTap;

  static const kPink = _SmartKidsHomeState.kPink;

  @override
  Widget build(BuildContext context) {
    final fill   = isSelected ? kPink.withOpacity(.81) : kPink.withOpacity(.60);
    final stroke = isSelected ? kPink : Colors.transparent;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: blobSize.width,
              height: blobSize.height,
              child: Stack(
                children: [
                  CustomPaint(
                    size: blobSize,
                    painter: _BlobPainter(fillColor: fill, strokeColor: stroke, strokeWidth: 1.5),
                  ),
                  Center(child: Image.asset(assetPath, width: 26, height: 26, fit: BoxFit.contain)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(title, style: titleStyle, textAlign: TextAlign.center, maxLines: 2),
            const SizedBox(height: 4),
            Text(subtitle, style: subtitleStyle, textAlign: TextAlign.center, maxLines: 2),
          ],
        ),
      ),
    );
  }
}

// Services : 139×142, contenu centré
class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.size,
    required this.title,
    required this.assetPath,
    required this.isSelected,
    required this.titleStyle,
    required this.onTap,
  });

  final Size size;
  final String title;
  final String assetPath;
  final bool isSelected;
  final TextStyle titleStyle;
  final VoidCallback onTap;

  static const kPink = _SmartKidsHomeState.kPink;
  static const kGrey = _SmartKidsHomeState.kGrey;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? kPink.withOpacity(.45) : Colors.white;
    final borderColor = isSelected ? kPink : kGrey;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size.width, // 139
        height: size.height, // 142
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: borderColor, width: 2),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,   // ← centré verticalement
          crossAxisAlignment: CrossAxisAlignment.center, // ← centré horizontalement
          children: [
            Image.asset(assetPath, width: 48, height: 48, fit: BoxFit.contain),
            const SizedBox(height: 10),
            Text(title, textAlign: TextAlign.center, maxLines: 2, style: titleStyle),
          ],
        ),
      ),
    );
  }
}

// Team : 230×66
class _TeamChip extends StatelessWidget {
  const _TeamChip({
    required this.size,
    required this.name,
    required this.role,
    required this.avatarPath,
    required this.isSelected,
    required this.nameStyle,
    required this.roleStyle,
    required this.onTap,
  });

  final Size size;
  final String name;
  final String role;
  final String avatarPath;
  final bool isSelected;
  final TextStyle nameStyle;
  final TextStyle roleStyle;
  final VoidCallback onTap;

  static const kPurple = _SmartKidsHomeState.kPurple;
  static const kGrey = _SmartKidsHomeState.kGrey;

  @override
  Widget build(BuildContext context) {
    final fill = isSelected ? kPurple : Colors.white;
    final border = Border.all(color: isSelected ? kPurple : kGrey, width: 1);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size.width,  // 230
        height: size.height, // 66
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(18),
          border: border,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: Row(
          children: [
            CircleAvatar(radius: 18, backgroundColor: Colors.white, backgroundImage: AssetImage(avatarPath)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center, // ← centré verticalement
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: nameStyle),
                  const SizedBox(height: 2),
                  Text(role, maxLines: 1, overflow: TextOverflow.ellipsis, style: roleStyle),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

// Contact : 141×129, coin soustrait + bulle icône
// ---------- Contact (coin soustrait + bulle icône) ----------
class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.size,
    required this.title,
    required this.subtitle,
    required this.assetPath,
  });

  final Size size;
  final String title;
  final String subtitle;
  final String assetPath;

  static const kTeal = _SmartKidsHomeState.kTeal;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size.width,   // 141
      height: size.height, // 129
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Carte
          Container(
            width: size.width,
            height: size.height,
            decoration: BoxDecoration(
              color: kTeal.withOpacity(.45),
              border: Border.all(color: kTeal),
              borderRadius: BorderRadius.circular(24),
            ),
            padding: const EdgeInsets.all(12),
            child: Center( // ← centre vertical + horizontal
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Titre : Poppins Medium 15
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Sous-titre : Montserrat Regular 12
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.montserrat(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bulle icône en coin (garde-la si tu veux l’effet "soustrait")
          Positioned(
            left: 12,
            top: -10,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: kTeal),
              ),
              alignment: Alignment.center,
              child: Image.asset(
                assetPath,
                width: 22,
                height: 22,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


/* ======================= PAINTERS ======================= */

// Accent en vague pour About us (opacité 29%)
class _AboutAccentPainter extends CustomPainter {
  _AboutAccentPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final r = Rect.fromLTWH(0, 0, size.width, size.height);
    final path = Path()
      ..moveTo(0, r.height * 0.80)
      ..quadraticBezierTo(r.width * 0.40, r.height * 0.90, r.width * 0.60, r.height * 0.75)
      ..quadraticBezierTo(r.width * 0.82, r.height * 0.60, r.width, r.height * 0.70)
      ..lineTo(r.width, r.height)
      ..lineTo(0, r.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _AboutAccentPainter oldDelegate) => oldDelegate.color != color;
}

// Blob organique (non circulaire) pour les features
class _BlobPainter extends CustomPainter {
  _BlobPainter({
    required this.fillColor,
    required this.strokeColor,
    this.strokeWidth = 0,
  });

  final Color fillColor;
  final Color strokeColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(0, 0, size.width, size.height);
    final path = _blobPath(r);

    final fill = Paint()..color = fillColor;
    canvas.drawPath(path, fill);

    if (strokeWidth > 0 && strokeColor.opacity > 0) {
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = strokeColor;
      canvas.drawPath(path, stroke);
    }
  }

  Path _blobPath(Rect r) {
    final w = r.width, h = r.height;
    final p = Path();
    p.moveTo(0.60 * w, 0.00 * h);
    p.cubicTo(0.90 * w, 0.02 * h, 1.00 * w, 0.32 * h, 1.00 * w, 0.50 * h);
    p.cubicTo(1.00 * w, 0.90 * h, 0.72 * w, 1.00 * h, 0.50 * w, 1.00 * h);
    p.cubicTo(0.05 * w, 1.00 * h, 0.00 * w, 0.65 * h, 0.00 * w, 0.45 * h);
    p.cubicTo(0.00 * w, 0.05 * h, 0.34 * w, -0.02 * h, 0.60 * w, 0.00 * h);
    p.close();
    return p;
  }

  @override
  bool shouldRepaint(covariant _BlobPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor || oldDelegate.strokeColor != strokeColor || oldDelegate.strokeWidth != strokeWidth;
}
