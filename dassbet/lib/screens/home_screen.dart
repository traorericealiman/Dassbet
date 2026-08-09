import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_storage.dart';
import '../widgets/fond.dart';
import '../widgets/navbar.dart';
import '../widgets/app_header.dart';
import 'amis_screen.dart';
import 'recharge/recharge_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _navIndex = 0;

  String _prenom = '';
  int _points = 0;

  @override
  void initState() {
    super.initState();
    _chargerUtilisateur();
  }

  Future<void> _chargerUtilisateur() async {
    final prenom = await AuthStorage.lirePrenom();
    final points = await AuthStorage.lirePoints();

    if (!mounted) return;
    setState(() {
      _prenom = prenom ?? '';
      _points = points;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Column(
        children: [
          AppHeader(
            prenom: _prenom,
            points: _points,
            onAddTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RechargeScreen()),
              );
              _chargerUtilisateur();
            },
          ),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 30, 20, 24),
                child: Column(
                  children: [
                    // ── Amis & parrainage (en haut) ──
                    _ActionRow(
                      icon: Icons.person_add_alt_1_rounded,
                      label: 'Inviter un ami',
                      sublabel: 'Gagnez des bonus à chaque invitation',
                      onTap: () {},
                    ),
                    const SizedBox(height: 12),
                    _ActionRow(
                      icon: Icons.link_rounded,
                      label: 'Ajouter par lien Dassbet',
                      sublabel: 'Connectez-vous via un lien d\u2019invitation',
                      onTap: () {},
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'CHOISISSEZ VOTRE MODE',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 21,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 38),
                    const _ModeTriangle(),
                  ],
                ),
              ),
            ),
          ),
          // ── Navbar directement dans le contenu, sans toucher à Fond ──
          NavBar(
            currentIndex: _navIndex,
            onTap: (i) => setState(() => _navIndex = i),
          ),
        ],
      ),
    );
  }
}

// ── Ligne d'action (inviter un ami / ajouter par lien) ───────────

class _ActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.16),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.35), width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 21),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        )),
                    const SizedBox(height: 1),
                    Text(sublabel,
                        style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.8),
                          fontWeight: FontWeight.w400,
                          fontSize: 11.5,
                        )),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: Colors.white.withOpacity(0.85), size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Triangle des modes (jeux / amis / en ligne) ──────────────────

class _ModeTriangle extends StatelessWidget {
  const _ModeTriangle();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 470,
      child: Stack(
        children: [
          // Lignes en pointillés (forme de V vers "EN LIGNE")
          Positioned.fill(
            child: CustomPaint(
              painter: _DashedTrianglePainter(),
            ),
          ),
          // JEUX – haut gauche
          Positioned(
            left: 12,
            top: 30,
            child: _ModeNode(
              label: 'JEUX',
              sublabel: 'Solo ou adversaires',
              icon: Icons.sports_esports_rounded,
              colors: const [Color(0xFFB23BD8), Color(0xFF7A1FC0)],
              size: 92,
            ),
          ),
          // AMIS – haut droite
          Positioned(
            right: 12,
            top: 30,
            child: _ModeNode(
              label: 'AMIS',
              sublabel: 'Invitez vos amis',
              icon: Icons.people_alt_rounded,
              colors: const [Color(0xFF3FA9E8), Color(0xFF1E6FD9)],
              size: 92,
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const AmisScreen())),
            ),
          ),
          // EN LIGNE – bas centre
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(
              child: _ModeNode(
                label: 'EN LIGNE',
                sublabel: 'Joueurs du monde entier',
                icon: Icons.sports_esports_rounded,
                colors: const [Color(0xFF36D86A), Color(0xFF18A24A)],
                size: 100,
                badge: Icons.public_rounded,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeNode extends StatelessWidget {
  final String label;
  final String sublabel;
  final IconData icon;
  final List<Color> colors;
  final double size;
  final IconData? badge;
  final VoidCallback? onTap;

  const _ModeNode({
    required this.label,
    required this.sublabel,
    required this.icon,
    required this.colors,
    required this.size,
    this.badge,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(size),
        onTap: onTap ?? () {},
        child: SizedBox(
          width: size + 30,
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: colors,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colors.last.withOpacity(0.5),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(icon, color: Colors.white, size: size * 0.42),
                  ),
                  if (badge != null)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F9E45),
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: Colors.white, width: 2),
                        ),
                        child: Icon(badge, color: Colors.white, size: 14),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sublabel,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.85),
                  fontWeight: FontWeight.w500,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Peintre des lignes en pointillés reliant les modes ────────────

class _DashedTrianglePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    // Points situés sous le texte des nœuds du haut (top + cercle + label + sous-label)
    final leftPoint = Offset(size.width * 0.27, 194);
    final rightPoint = Offset(size.width * 0.73, 194);
    // Juste au-dessus du cercle "EN LIGNE" (avant son propre label)
    final bottomPoint = Offset(size.width * 0.5, size.height - 150);

    _drawDashedLine(canvas, leftPoint, bottomPoint, paint);
    _drawDashedLine(canvas, rightPoint, bottomPoint, paint);
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const dashWidth = 6.0;
    const dashSpace = 6.0;
    final totalDistance = (end - start).distance;
    final dashCount = (totalDistance / (dashWidth + dashSpace)).floor();
    final dx = (end.dx - start.dx) / totalDistance;
    final dy = (end.dy - start.dy) / totalDistance;

    double currentDistance = 0;
    for (int i = 0; i < dashCount; i++) {
      final p1 = Offset(
        start.dx + dx * currentDistance,
        start.dy + dy * currentDistance,
      );
      currentDistance += dashWidth;
      final p2 = Offset(
        start.dx + dx * currentDistance,
        start.dy + dy * currentDistance,
      );
      canvas.drawLine(p1, p2, paint);
      currentDistance += dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
