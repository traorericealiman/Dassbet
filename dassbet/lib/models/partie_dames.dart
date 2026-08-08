/// Contenu d'une case du plateau : 'j1p', 'j1d', 'j2p', 'j2d', ou null (vide).
typedef ContenuCase = String?;

/// Un coup légal (ou joué) : chemin complet des cases traversées,
/// et liste des cases dont la pièce a été capturée.
class CoupDames {
  final List<int> chemin;
  final List<int> prises;

  const CoupDames({required this.chemin, required this.prises});

  factory CoupDames.fromJson(Map<String, dynamic> json) {
    return CoupDames(
      chemin: (json['chemin'] as List<dynamic>? ?? [])
          .map((e) => (e as num).toInt())
          .toList(),
      prises: (json['prises'] as List<dynamic>? ?? [])
          .map((e) => (e as num).toInt())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {'chemin': chemin, 'prises': prises};

  int get depart => chemin.first;
  int get arrivee => chemin.last;
  bool get estUnePrise => prises.isNotEmpty;
}

class PartieDames {
  final String id;
  final String statut; // en_attente_adversaire | en_cours | termine_j1 | termine_j2 | nulle | annulee
  final Map<int, String> plateau; // case (1-50) -> contenu
  final String tour; // 'j1' | 'j2'
  final String monCamp; // 'j1' | 'j2'
  final bool cEstMonTour;
  final int mise;
  final int gainPotentiel;
  final bool contreRobot;
  final String? niveauRobot;
  final String adversaire;
  final List<CoupDames> coupsLegaux;
  final int coupsSansPrise;

  const PartieDames({
    required this.id,
    required this.statut,
    required this.plateau,
    required this.tour,
    required this.monCamp,
    required this.cEstMonTour,
    required this.mise,
    required this.gainPotentiel,
    required this.contreRobot,
    required this.niveauRobot,
    required this.adversaire,
    required this.coupsLegaux,
    required this.coupsSansPrise,
  });

  factory PartieDames.fromJson(Map<String, dynamic> json) {
    final plateauJson = json['plateau'] as Map<String, dynamic>? ?? {};
    final plateau = <int, String>{
      for (final entry in plateauJson.entries)
        int.parse(entry.key): entry.value as String,
    };

    return PartieDames(
      id: json['id'] as String? ?? '',
      statut: json['statut'] as String? ?? 'en_cours',
      plateau: plateau,
      tour: json['tour'] as String? ?? 'j1',
      monCamp: json['mon_camp'] as String? ?? 'j1',
      cEstMonTour: json['c_est_mon_tour'] as bool? ?? false,
      mise: (json['mise'] as num?)?.toInt() ?? 0,
      gainPotentiel: (json['gain_potentiel'] as num?)?.toInt() ?? 0,
      contreRobot: json['contre_robot'] as bool? ?? false,
      niveauRobot: json['niveau_robot'] as String?,
      adversaire: json['adversaire'] as String? ?? 'Adversaire',
      coupsLegaux: (json['coups_legaux'] as List<dynamic>? ?? [])
          .map((e) => CoupDames.fromJson(e as Map<String, dynamic>))
          .toList(),
      coupsSansPrise: (json['coups_sans_prise'] as num?)?.toInt() ?? 0,
    );
  }

  bool get enAttenteAdversaire => statut == 'en_attente_adversaire';
  bool get enCours => statut == 'en_cours';
  bool get estTerminee =>
      statut == 'termine_j1' ||
      statut == 'termine_j2' ||
      statut == 'nulle' ||
      statut == 'annulee';

  bool get jaiGagne =>
      (statut == 'termine_j1' && monCamp == 'j1') ||
      (statut == 'termine_j2' && monCamp == 'j2');

  bool get estNulle => statut == 'nulle';

  /// Coups légaux groupés par case de départ (pratique pour l'UI).
  Map<int, List<CoupDames>> get coupsParDepart {
    final map = <int, List<CoupDames>>{};
    for (final c in coupsLegaux) {
      map.putIfAbsent(c.depart, () => []).add(c);
    }
    return map;
  }
}
