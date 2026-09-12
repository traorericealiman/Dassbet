import 'package:flutter/material.dart';

/// Types de notifications supportés par le backend (table `notifications`).
enum TypeNotification {
  demandeAmi,
  nouvelAmi,
  demandeMatch,
  gain,
  perte,
  systeme,
}

TypeNotification _typeDepuisTexte(String? texte) {
  switch (texte) {
    case 'demande_ami':
      return TypeNotification.demandeAmi;
    case 'nouvel_ami':
      return TypeNotification.nouvelAmi;
    case 'demande_match':
      return TypeNotification.demandeMatch;
    case 'gain':
      return TypeNotification.gain;
    case 'perte':
      return TypeNotification.perte;
    default:
      return TypeNotification.systeme;
  }
}

class NotificationDassbet {
  final String id;
  final TypeNotification type;
  final String titre;
  final String message;
  final String? amitieId;
  final String? partieDamesId;
  final String? partieGodeId;
  final bool lue;
  final DateTime? createdAt;

  const NotificationDassbet({
    required this.id,
    required this.type,
    required this.titre,
    required this.message,
    required this.amitieId,
    this.partieDamesId,
    this.partieGodeId,
    required this.lue,
    required this.createdAt,
  });

  factory NotificationDassbet.fromJson(Map<String, dynamic> json) {
    return NotificationDassbet(
      id: json['id'] as String? ?? '',
      type: _typeDepuisTexte(json['type'] as String?),
      titre: json['titre'] as String? ?? '',
      message: json['message'] as String? ?? '',
      amitieId: json['amitie_id'] as String?,
      partieDamesId: json['partie_dames_id'] as String?,
      partieGodeId: json['partie_gode_id'] as String?,
      lue: json['lue'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  /// Icône associée au type de notification.
  IconData get icone {
    switch (type) {
      case TypeNotification.demandeAmi:
        return Icons.person_add_alt_1_rounded;
      case TypeNotification.nouvelAmi:
        return Icons.people_alt_rounded;
      case TypeNotification.demandeMatch:
        return Icons.sports_esports_rounded;
      case TypeNotification.gain:
        return Icons.emoji_events_rounded;
      case TypeNotification.perte:
        return Icons.trending_down_rounded;
      case TypeNotification.systeme:
        return Icons.campaign_rounded;
    }
  }

  /// Couleur d'accent associée au type de notification.
  Color get couleur {
    switch (type) {
      case TypeNotification.demandeAmi:
        return const Color(0xFF3FA9E8);
      case TypeNotification.nouvelAmi:
        return const Color(0xFF36D86A);
      case TypeNotification.demandeMatch:
        return const Color(0xFFFFC400);
      case TypeNotification.gain:
        return const Color(0xFF36D86A);
      case TypeNotification.perte:
        return const Color(0xFFE84C4C);
      case TypeNotification.systeme:
        return const Color(0xFFB98CE0);
    }
  }

  /// Texte lisible pour l'ancienneté (ex. "il y a 5 min").
  String get texteRelatif {
    if (createdAt == null) return '';
    final diff = DateTime.now().toUtc().difference(createdAt!.toUtc());

    if (diff.inMinutes < 1) return 'À l\u2019instant';
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';
    if (diff.inDays < 7) return 'Il y a ${diff.inDays} j';
    return 'Il y a plus d\u2019une semaine';
  }
}
