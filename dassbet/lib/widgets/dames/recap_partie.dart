import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'plateau_dames.dart';

class RecapPartie extends StatelessWidget {
  final Map<int, String> plateau;
  final String monCamp;
  final String nomAdversaire;
  final int mise;
  final int gainPotentiel;

  const RecapPartie({
    super.key,
    required this.plateau,
    required this.monCamp,
    required this.nomAdversaire,
    required this.mise,
    required this.gainPotentiel,
  });

  @override
  Widget build(BuildContext context) {
    final autreCamp = monCamp == 'j1' ? 'j2' : 'j1';

    final mesPions = plateau.values.where((v) => v == '${monCamp}p').length;
    final mesDames = plateau.values.where((v) => v == '${monCamp}d').length;
    final sesPions = plateau.values.where((v) => v == '${autreCamp}p').length;
    final sesDames = plateau.values.where((v) => v == '${autreCamp}d').length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.26)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _BlocJoueur(
              label: 'VOUS',
              pions: mesPions,
              dames: mesDames,
              couleurPiece: DamesTheme.pionJ1,
              aligneGauche: true,
              avantage: mesPions + mesDames * 2 > sesPions + sesDames * 2,
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: DamesTheme.accentOr.withOpacity(0.22),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('MISE',
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.8),
                      fontWeight: FontWeight.w700,
                      fontSize: 9,
                      letterSpacing: 0.8,
                    )),
                Text('$mise',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    )),
              ],
            ),
          ),
          Expanded(
            child: _BlocJoueur(
              label: nomAdversaire.toUpperCase(),
              pions: sesPions,
              dames: sesDames,
              couleurPiece: DamesTheme.pionJ2,
              aligneGauche: false,
              avantage: sesPions + sesDames * 2 > mesPions + mesDames * 2,
            ),
          ),
        ],
      ),
    );
  }
}

class _BlocJoueur extends StatelessWidget {
  final String label;
  final int pions;
  final int dames;
  final Color couleurPiece;
  final bool aligneGauche;
  final bool avantage;

  const _BlocJoueur({
    required this.label,
    required this.pions,
    required this.dames,
    required this.couleurPiece,
    required this.aligneGauche,
    required this.avantage,
  });

  @override
  Widget build(BuildContext context) {
    final contenu = [
      _PastillePiece(couleur: couleurPiece, valeur: pions, dame: false),
      const SizedBox(width: 10),
      _PastillePiece(couleur: couleurPiece, valeur: dames, dame: true),
    ];

    return Column(
      crossAxisAlignment:
          aligneGauche ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisAlignment:
              aligneGauche ? MainAxisAlignment.start : MainAxisAlignment.end,
          children: [
            if (avantage) ...[
              const Icon(Icons.trending_up_rounded,
                  color: Color(0xFF36D86A), size: 13),
              const SizedBox(width: 3),
            ],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.85),
                  fontWeight: FontWeight.w700,
                  fontSize: 10.5,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: aligneGauche ? contenu : contenu.reversed.toList(),
        ),
      ],
    );
  }
}

class _PastillePiece extends StatelessWidget {
  final Color couleur;
  final int valeur;
  final bool dame;

  const _PastillePiece({
    required this.couleur,
    required this.valeur,
    required this.dame,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: couleur,
            border: Border.all(color: Colors.black.withOpacity(0.35)),
          ),
          alignment: Alignment.center,
          child: dame
              ? const Icon(Icons.stars_rounded,
                  size: 10, color: DamesTheme.accentOr)
              : null,
        ),
        const SizedBox(width: 4),
        Text('$valeur',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            )),
      ],
    );
  }
}
