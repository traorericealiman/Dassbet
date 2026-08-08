class Ami {
  final String amitieId;
  final String id;
  final String prenom;
  final bool enLigne;
  final DateTime? derniereConnexion;

  const Ami({
    required this.amitieId,
    required this.id,
    required this.prenom,
    required this.enLigne,
    required this.derniereConnexion,
  });

  factory Ami.fromJson(Map<String, dynamic> json) {
    return Ami(
      amitieId: json['amitie_id'] as String? ?? '',
      id: json['id'] as String? ?? '',
      prenom: json['prenom'] as String? ?? 'Utilisateur',
      enLigne: json['en_ligne'] as bool? ?? false,
      derniereConnexion: json['derniere_connexion'] != null
          ? DateTime.tryParse(json['derniere_connexion'] as String)
          : null,
    );
  }

  /// Texte lisible pour la dernière connexion (ex. "Vu il y a 5 min").
  String get statutTexte {
    if (enLigne) return 'En ligne';
    if (derniereConnexion == null) return 'Hors ligne';

    final diff = DateTime.now().toUtc().difference(derniereConnexion!.toUtc());

    if (diff.inMinutes < 1) return 'Vu à l\u2019instant';
    if (diff.inMinutes < 60) return 'Vu il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Vu il y a ${diff.inHours} h';
    if (diff.inDays < 7) return 'Vu il y a ${diff.inDays} j';
    return 'Vu récemment';
  }
}
