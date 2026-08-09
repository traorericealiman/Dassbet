/// Un pack de recharge de pièces (style TikTok : plus le pack est gros,
/// meilleur est le taux pièces/franc).
class PackRecharge {
  final int pieces;
  final int prixF;
  final String? badge; // ex: 'Populaire', 'Meilleure offre'

  const PackRecharge({
    required this.pieces,
    required this.prixF,
    this.badge,
  });

  /// Taux d'affichage (F pour 1 pièce), pour montrer le bonus visuellement.
  double get tauxParPiece => prixF / pieces;
}

/// Packs proposés — le taux s'améliore avec la taille du pack, comme les
/// paliers de pièces TikTok / diamants divers.
const List<PackRecharge> kPacksRecharge = [
  PackRecharge(pieces: 100, prixF: 200),
  PackRecharge(pieces: 275, prixF: 500),
  PackRecharge(pieces: 600, prixF: 1000, badge: 'Populaire'),
  PackRecharge(pieces: 1300, prixF: 2000),
  PackRecharge(pieces: 3500, prixF: 5000, badge: 'Meilleure offre'),
  PackRecharge(pieces: 7500, prixF: 10000),
];
