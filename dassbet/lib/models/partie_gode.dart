/// Une manche déjà jouée : dés des deux joueurs + totaux.
class MancheGode {
  final List<int> j1;
  final List<int> j2;
  final int totalJ1;
  final int totalJ2;

  const MancheGode({
    required this.j1,
    required this.j2,
    required this.totalJ1,
    required this.totalJ2,
  });

  factory MancheGode.fromJson(Map<String, dynamic> json) {
    return MancheGode(
      j1: (json['j1'] as List<dynamic>? ?? []).map((e) => (e as num).toInt()).toList(),
      j2: (json['j2'] as List<dynamic>? ?? []).map((e) => (e as num).toInt()).toList(),
      totalJ1: (json['total_j1'] as num?)?.toInt() ?? 0,
      totalJ2: (json['total_j2'] as num?)?.toInt() ?? 0,
    );
  }

  bool egalite(String monCamp) => totalJ1 == totalJ2;
  bool jaiGagneCetteManche(String monCamp) =>
      monCamp == 'j1' ? totalJ1 > totalJ2 : totalJ2 > totalJ1;
}

class PartieGode {
  final String id;
  final String statut; // en_attente_adversaire | en_cours | termine_j1 | termine_j2 | annulee
  final String monCamp; // 'j1' | 'j2'
  final int mise;
  final int gainPotentiel;
  final bool contreRobot;
  final String adversaire;
  final List<MancheGode> manches;
  final List<int>? monLancer;
  final bool adversaireALance;
  final bool cEstAMoiDeLancer;

  const PartieGode({
    required this.id,
    required this.statut,
    required this.monCamp,
    required this.mise,
    required this.gainPotentiel,
    required this.contreRobot,
    required this.adversaire,
    required this.manches,
    required this.monLancer,
    required this.adversaireALance,
    required this.cEstAMoiDeLancer,
  });

  factory PartieGode.fromJson(Map<String, dynamic> json) {
    return PartieGode(
      id: json['id'] as String? ?? '',
      statut: json['statut'] as String? ?? 'en_cours',
      monCamp: json['mon_camp'] as String? ?? 'j1',
      mise: (json['mise'] as num?)?.toInt() ?? 0,
      gainPotentiel: (json['gain_potentiel'] as num?)?.toInt() ?? 0,
      contreRobot: json['contre_robot'] as bool? ?? false,
      adversaire: json['adversaire'] as String? ?? 'Adversaire',
      manches: (json['manches'] as List<dynamic>? ?? [])
          .map((e) => MancheGode.fromJson(e as Map<String, dynamic>))
          .toList(),
      monLancer: (json['mon_lancer'] as List<dynamic>?)
          ?.map((e) => (e as num).toInt())
          .toList(),
      adversaireALance: json['adversaire_a_lance'] as bool? ?? false,
      cEstAMoiDeLancer: json['c_est_a_moi_de_lancer'] as bool? ?? false,
    );
  }

  bool get enAttenteAdversaire => statut == 'en_attente_adversaire';
  bool get enCours => statut == 'en_cours';
  bool get estTerminee =>
      statut == 'termine_j1' || statut == 'termine_j2' || statut == 'annulee';

  bool get jaiGagne =>
      (statut == 'termine_j1' && monCamp == 'j1') ||
      (statut == 'termine_j2' && monCamp == 'j2');

  /// Dernière manche jouée (nulle si aucune manche terminée pour l'instant).
  MancheGode? get derniereManche => manches.isEmpty ? null : manches.last;

  /// Nombre de manches nulles (égalités) avant le dénouement.
  int get nbEgalites => manches.length;
}
