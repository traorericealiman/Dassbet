import 'package:flutter/material.dart';

/// Couleurs du plateau — thème "bois" chaud, cohérent avec l'identité Dassbet.
class DamesTheme {
  static const caseClaire = Color(0xFFE8C89A);
  static const caseClaireClair = Color(0xFFF3DDB8);
  static const caseSombre = Color(0xFF6B4226);
  static const caseSombreClair = Color(0xFF7C4E2C);
  static const caseSombreSurbrillee = Color(0xFF8A5A34);
  static const pionJ1 = Color(0xFFFDF7ED); // pièces claires
  static const pionJ1Ombre = Color(0xFFC9BBA3);
  static const pionJ2 = Color(0xFF3A322D); // pièces sombres
  static const pionJ2Ombre = Color(0xFF000000);
  static const accentOr = Color(0xFFFFC400);
  static const destination = Color(0xFF36D86A);
  static const prise = Color(0xFFE84C4C);
  // Couleur dédiée aux indications "c'est le robot / l'adversaire qui
  // réfléchit" — distincte du vert (mes destinations) pour qu'on ne
  // confonde jamais qui est en train de jouer.
  static const reflexionAdverse = Color(0xFFFF8A3D);
}

/// (ligne, colonne) <-> numéro de case (1-50) — même logique que le backend.
int? rcVersCase(int ligne, int colonne) {
  if (ligne < 0 || ligne > 9 || colonne < 0 || colonne > 9) return null;
  if ((ligne + colonne) % 2 == 0) return null;
  final pos = colonne ~/ 2;
  return ligne * 5 + pos + 1;
}

int caseVersLigne(int caseNum) => (caseNum - 1) ~/ 5;

/// Une pièce arrivant sur la dernière rangée adverse devient dame.
bool estRangeeDePromotion(int caseNum, String camp) {
  final ligne = caseVersLigne(caseNum);
  return camp == 'j1' ? ligne == 0 : ligne == 9;
}

/// Applique un coup déjà connu (choisi par le joueur) à une copie du
/// plateau — utilisé pour un affichage optimiste immédiat, en attendant
/// la confirmation (et le coup du robot / adversaire) côté serveur.
Map<int, String> appliquerCoupLocal(
  Map<int, String> plateau,
  String camp,
  List<int> chemin,
  List<int> prises,
) {
  final nouveau = Map<int, String>.from(plateau);
  final depart = chemin.first;
  final arrivee = chemin.last;
  final contenu = nouveau[depart];
  if (contenu == null || contenu.length < 3) return plateau;

  final typePiece = contenu[2];
  for (final c in prises) {
    nouveau.remove(c);
  }
  nouveau.remove(depart);

  final typeFinal =
      (typePiece == 'p' && estRangeeDePromotion(arrivee, camp)) ? 'd' : typePiece;
  nouveau[arrivee] = '$camp$typeFinal';
  return nouveau;
}

/// Un coup détecté par différence entre deux états du plateau (utilisé
/// pour "rejouer" visuellement le coup du robot ou de l'adversaire,
/// puisque le serveur ne renvoie que l'état final).
class CoupDetecte {
  final int depart;
  final int arrivee;
  final Set<int> prises;

  const CoupDetecte({
    required this.depart,
    required this.arrivee,
    required this.prises,
  });
}

/// Compare deux plateaux pour retrouver le coup joué par [camp] entre
/// [avant] et [apres]. Retourne null si aucun coup net n'est détectable
/// (ex : état incohérent, aucune différence).
CoupDetecte? detecterCoup(
  Map<int, String> avant,
  Map<int, String> apres,
  String camp,
) {
  int? depart;
  int? arrivee;
  final prises = <int>{};

  for (final entry in avant.entries) {
    if (!apres.containsKey(entry.key)) {
      if (entry.value.startsWith(camp)) {
        depart = entry.key;
      } else {
        prises.add(entry.key);
      }
    }
  }
  for (final key in apres.keys) {
    if (!avant.containsKey(key)) {
      arrivee = key;
    }
  }

  if (depart == null || arrivee == null) return null;
  return CoupDetecte(depart: depart, arrivee: arrivee, prises: prises);
}

class PlateauDames extends StatelessWidget {
  final Map<int, String> plateau;
  final String monCamp; // 'j1' ou 'j2' — détermine l'orientation d'affichage
  final int? caseSelectionnee;
  final Set<int> destinationsPossibles;
  final Set<int> casesEnPrise; // pièces qui seraient capturées par le coup en cours de sélection
  final ValueChanged<int> onTapCase;
  final bool interactif;

  /// Case où se trouve la pièce que le robot / l'adversaire s'apprête
  /// à jouer — affichée exactement comme une sélection du joueur, mais
  /// dans la couleur [DamesTheme.reflexionAdverse].
  final int? caseAdversaire;
  final Set<int> destinationAdversaire;
  final Set<int> casesEnPriseAdversaire;

  const PlateauDames({
    super.key,
    required this.plateau,
    required this.monCamp,
    required this.onTapCase,
    this.caseSelectionnee,
    this.destinationsPossibles = const {},
    this.casesEnPrise = const {},
    this.interactif = true,
    this.caseAdversaire,
    this.destinationAdversaire = const {},
    this.casesEnPriseAdversaire = const {},
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF5A3517), Color(0xFF2E1A0B)],
          ),
          border: Border.all(color: const Color(0xFF1F1108), width: 3),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.45),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: DamesTheme.accentOr.withOpacity(0.06),
              blurRadius: 2,
              spreadRadius: 1,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Column(
            children: List.generate(10, (displayRow) {
              return Expanded(
                child: Row(
                  children: List.generate(10, (displayCol) {
                    final ligne =
                        monCamp == 'j1' ? displayRow : 9 - displayRow;
                    final colonne =
                        monCamp == 'j1' ? displayCol : 9 - displayCol;
                    final caseNum = rcVersCase(ligne, colonne);
                    final estCoinClair = (displayRow + displayCol) % 2 == 0;
                    return Expanded(
                      child: _buildCase(caseNum, displayRow, displayCol, estCoinClair),
                    );
                  }),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildCase(int? caseNum, int row, int col, bool estClaire) {
    if (caseNum == null) {
      // Case claire, non jouable — léger dégradé "bois clair" pour un
      // rendu plus proche d'un vrai plateau photographié.
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: (row + col) % 4 == 0
                ? [DamesTheme.caseClaireClair, DamesTheme.caseClaire]
                : [DamesTheme.caseClaire, DamesTheme.caseClaireClair],
          ),
        ),
      );
    }

    final estSelectionnee = caseNum == caseSelectionnee;
    final estDestination = destinationsPossibles.contains(caseNum);
    final estEnPrise = casesEnPrise.contains(caseNum);
    final estCaseAdversaire = caseNum == caseAdversaire;
    final estDestinationAdverse = destinationAdversaire.contains(caseNum);
    final estEnPriseAdverse = casesEnPriseAdversaire.contains(caseNum);
    final contenu = plateau[caseNum];

    Color couleurFond;
    if (estSelectionnee) {
      couleurFond = DamesTheme.caseSombreSurbrillee;
    } else if (estCaseAdversaire) {
      couleurFond = Color.lerp(
          DamesTheme.caseSombre, DamesTheme.reflexionAdverse, 0.35)!;
    } else {
      couleurFond = DamesTheme.caseSombre;
    }

    return GestureDetector(
      onTap: interactif ? () => onTapCase(caseNum) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [couleurFond, Color.lerp(couleurFond, Colors.black, 0.18)!],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (contenu != null)
              _Piece(
                contenu: contenu,
                enPrise: estEnPrise || estEnPriseAdverse,
                miseEnAvant: estCaseAdversaire,
              ),
            if (estDestination)
              _PastilleDestination(
                couleur: DamesTheme.destination,
                pleine: true,
              ),
            if (estDestinationAdverse)
              _PastilleDestination(
                couleur: DamesTheme.reflexionAdverse,
                pleine: false,
              ),
          ],
        ),
      ),
    );
  }
}

class _PastilleDestination extends StatelessWidget {
  final Color couleur;
  final bool pleine;

  const _PastilleDestination({required this.couleur, required this.pleine});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1.0),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
      builder: (context, valeur, child) {
        return Opacity(
          opacity: pleine ? 1.0 : (0.55 + 0.45 * valeur),
          child: FractionallySizedBox(
            widthFactor: pleine ? 0.34 : 0.5 * valeur,
            heightFactor: pleine ? 0.34 : 0.5 * valeur,
            child: Container(
              decoration: BoxDecoration(
                color: pleine ? couleur.withOpacity(0.85) : Colors.transparent,
                shape: BoxShape.circle,
                border: pleine
                    ? null
                    : Border.all(color: couleur.withOpacity(0.9), width: 3),
                boxShadow: [
                  BoxShadow(
                    color: couleur.withOpacity(0.6),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Piece extends StatelessWidget {
  final String contenu; // 'j1p', 'j1d', 'j2p', 'j2d'
  final bool enPrise;
  final bool miseEnAvant;

  const _Piece({
    required this.contenu,
    required this.enPrise,
    this.miseEnAvant = false,
  });

  @override
  Widget build(BuildContext context) {
    final estJ1 = contenu.startsWith('j1');
    final estDame = contenu.endsWith('d');
    final couleurPrincipale = estJ1 ? DamesTheme.pionJ1 : DamesTheme.pionJ2;
    final couleurOmbre = estJ1 ? DamesTheme.pionJ1Ombre : DamesTheme.pionJ2Ombre;
    final couleurBordure = estEnPriseBordure(enPrise, miseEnAvant);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.85, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      builder: (context, echelle, child) => Transform.scale(scale: echelle, child: child),
      child: FractionallySizedBox(
        widthFactor: 0.80,
        heightFactor: 0.80,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [couleurPrincipale, couleurOmbre],
              center: const Alignment(-0.3, -0.35),
              radius: 0.95,
              stops: const [0.35, 1.0],
            ),
            border: Border.all(
              color: couleurBordure,
              width: (enPrise || miseEnAvant) ? 2.5 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 5,
                offset: const Offset(0, 3),
              ),
              if (miseEnAvant)
                BoxShadow(
                  color: DamesTheme.reflexionAdverse.withOpacity(0.7),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
            ],
          ),
          alignment: Alignment.center,
          // Anneau intérieur gravé — évoque le relief des vrais pions
          // de dames métalliques/en bois tournés.
          child: FractionallySizedBox(
            widthFactor: 0.62,
            heightFactor: 0.62,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: (estJ1 ? Colors.black : Colors.white)
                      .withOpacity(0.18),
                  width: 1.4,
                ),
              ),
              alignment: Alignment.center,
              child: estDame
                  ? const Icon(
                      Icons.stars_rounded,
                      size: 18,
                      color: DamesTheme.accentOr,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  static Color estEnPriseBordure(bool enPrise, bool miseEnAvant) {
    if (enPrise) return DamesTheme.prise;
    if (miseEnAvant) return DamesTheme.reflexionAdverse;
    return Colors.black.withOpacity(0.35);
  }
}
