import 'package:dassbet/screens/dames/dames_choix_adversaire_screen.dart';
import 'package:dassbet/screens/gode/gode_choix_adversaire_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_storage.dart';
import '../widgets/fond.dart';
import '../widgets/navbar.dart';
import '../widgets/app_header.dart';
import '../models/game_item.dart';

class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  int _navIndex = 2; 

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
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 40, 20, 8),
            child: Text(
              'SÉLECTIONNEZ UN JEU',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 21,
                letterSpacing: 0.4,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                children: [
                  for (int i = 0; i < kGames.length; i++) ...[
                    if (i > 0) const SizedBox(height: 20),
                    Expanded(child: _GameCard(game: kGames[i])),
                  ],
                ],
              ),
            ),
          ),
          NavBar(
            currentIndex: _navIndex,
            onTap: (i) => setState(() => _navIndex = i),
          ),
        ],
      ),
    );
  }
}

// ── Carte d'un jeu : cadre orange clair + image plus petite + texte blanc ──

class _GameCard extends StatelessWidget {
  final GameItem game;
  const _GameCard({required this.game});

  static const _padding = 16.0;
  static const _espacement = 14.0;
  // Assez de marge pour le titre (20px w800) + le sous-titre (13.5px)
  // avec leur interligne réel, sans jamais déborder de la carte.
  static const _hauteurTexte = 62.0;

  void _onTap(BuildContext context) {
    if (game.title == 'DAMES') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const DamesChoixAdversaireScreen(),
        ),
      );
    } else if (game.title == 'LE GODÉ') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const GodeChoixAdversaireScreen(),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${game.title} : disponible bientôt'),
          duration: const Duration(seconds: 1),
          backgroundColor: const Color(0xFFFF6500),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // La carte n'est large que de ce qu'il faut pour loger l'image
        // (carrée) + son padding — pas toute la largeur de l'écran.
        // Pas de plancher forcé : sur un très petit écran, l'image doit
        // pouvoir rétrécir davantage plutôt que de déborder de la carte.
        final tailleImage = (constraints.maxHeight -
                _hauteurTexte -
                _espacement -
                _padding * 2)
            .clamp(0.0, double.infinity);
        final largeurCarte = tailleImage + _padding * 2;

        return Center(
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => _onTap(context),
              child: Container(
                width: largeurCarte,
                padding: const EdgeInsets.all(_padding),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.25),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        game.imagePath,
                        width: tailleImage,
                        height: tailleImage,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: tailleImage,
                          height: tailleImage,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: game.fallbackGradient,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Icon(
                            game.fallbackIcon,
                            color: Colors.white,
                            size: 56,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: _espacement),
                    // ── Nom (blanc gras) + sous-titre, centrés ──
                    Text(
                      game.title,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      game.subtitle,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.85),
                        fontWeight: FontWeight.w500,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}