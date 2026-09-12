import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../widgets/fond.dart';
import '../../widgets/dassbet_widgets.dart';
import 'dames_amis_screen.dart';
import 'dames_robot_screen.dart';
import 'dames_matchmaking_screen.dart';

/// Premier écran du flux "Jeu de dames" : ami, robot ou adversaire aléatoire.
class DamesChoixAdversaireScreen extends StatelessWidget {
  const DamesChoixAdversaireScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.maybePop(context),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.22),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white, size: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('JEU DE DAMES',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 26,
                  letterSpacing: 0.4,
                )),
            const SizedBox(height: 6),
            Text(
              'Règles internationales (10x10) — Choisissez contre qui jouer.',
              style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.85),
                fontWeight: FontWeight.w500,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 32),
            _OptionCard(
              icon: Icons.people_alt_rounded,
              titre: 'Jouer avec un ami',
              sousTitre: 'Défiez l\u2019un de vos amis connectés',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DamesAmisScreen()),
              ),
            ),
            const SizedBox(height: 16),
            _OptionCard(
              icon: Icons.smart_toy_rounded,
              titre: 'Jouer contre le Robot',
              sousTitre: 'Choisissez le niveau de difficulté',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DamesRobotScreen()),
              ),
            ),
            const SizedBox(height: 16),
            _OptionCard(
              icon: Icons.public_rounded,
              titre: 'Adversaire aléatoire',
              sousTitre: 'Affrontez un joueur en ligne au hasard',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const DamesMatchmakingScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final IconData icon;
  final String titre;
  final String sousTitre;
  final VoidCallback onTap;

  const _OptionCard({
    required this.icon,
    required this.titre,
    required this.sousTitre,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: DassbetColors.orangeDark, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titre,
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF2A2A2A),
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        )),
                    const SizedBox(height: 3),
                    Text(sousTitre,
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF707070),
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                        )),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: DassbetColors.orangeDark.withOpacity(0.7)),
            ],
          ),
        ),
      ),
    );
  }
}
