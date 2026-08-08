import 'package:flutter/material.dart';

/// Couleurs du plateau — thème "bois" chaud, cohérent avec l'identité Dassbet.
class DamesTheme {
  static const caseClaire = Color(0xFFEFD9B4);
  static const caseSombre = Color(0xFF6B4226);
  static const caseSombreSurbrillee = Color(0xFF8A5A34);
  static const pionJ1 = Color(0xFFFAF3E8); // pièces claires
  static const pionJ1Ombre = Color(0xFFC9BBA3);
  static const pionJ2 = Color(0xFF2A2320); // pièces sombres
  static const pionJ2Ombre = Color(0xFF000000);
  static const accentOr = Color(0xFFFFC400);
  static const destination = Color(0xFF36D86A);
  static const prise = Color(0xFFE84C4C);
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

class PlateauDames extends StatelessWidget {
  final Map<int, String> plateau;
  final String monCamp; // 'j1' ou 'j2' — détermine l'orientation d'affichage
  final int? caseSelectionnee;
  final Set<int> destinationsPossibles;
  final Set<int> casesEnPrise; // pièces qui seraient capturées par le coup en cours de sélection
  final ValueChanged<int> onTapCase;
  final bool interactif;

  const PlateauDames({
    super.key,
    required this.plateau,
    required this.monCamp,
    required this.onTapCase,
    this.caseSelectionnee,
    this.destinationsPossibles = const {},
    this.casesEnPrise = const {},
    this.interactif = true,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF3E2712), width: 5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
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
                  return Expanded(child: _buildCase(caseNum));
                }),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildCase(int? caseNum) {
    if (caseNum == null) {
      // Case claire, non jouable
      return Container(color: DamesTheme.caseClaire);
    }

    final estSelectionnee = caseNum == caseSelectionnee;
    final estDestination = destinationsPossibles.contains(caseNum);
    final estEnPrise = casesEnPrise.contains(caseNum);
    final contenu = plateau[caseNum];

    return GestureDetector(
      onTap: interactif ? () => onTapCase(caseNum) : null,
      child: Container(
        color: estSelectionnee
            ? DamesTheme.caseSombreSurbrillee
            : DamesTheme.caseSombre,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (contenu != null) _Piece(contenu: contenu, enPrise: estEnPrise),
            if (estDestination)
              FractionallySizedBox(
                widthFactor: 0.34,
                heightFactor: 0.34,
                child: Container(
                  decoration: BoxDecoration(
                    color: DamesTheme.destination.withOpacity(0.85),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: DamesTheme.destination.withOpacity(0.6),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Piece extends StatelessWidget {
  final String contenu; // 'j1p', 'j1d', 'j2p', 'j2d'
  final bool enPrise;

  const _Piece({required this.contenu, required this.enPrise});

  @override
  Widget build(BuildContext context) {
    final estJ1 = contenu.startsWith('j1');
    final estDame = contenu.endsWith('d');
    final couleurPrincipale = estJ1 ? DamesTheme.pionJ1 : DamesTheme.pionJ2;
    final couleurOmbre = estJ1 ? DamesTheme.pionJ1Ombre : DamesTheme.pionJ2Ombre;

    return FractionallySizedBox(
      widthFactor: 0.78,
      heightFactor: 0.78,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [couleurPrincipale, couleurOmbre],
            center: const Alignment(-0.3, -0.3),
            radius: 0.9,
          ),
          border: Border.all(
            color: enPrise ? DamesTheme.prise : Colors.black.withOpacity(0.35),
            width: enPrise ? 2.5 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.45),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: estDame
            ? Icon(
                Icons.stars_rounded,
                size: 18,
                color: estJ1 ? DamesTheme.accentOr : DamesTheme.accentOr,
              )
            : null,
      ),
    );
  }
}
