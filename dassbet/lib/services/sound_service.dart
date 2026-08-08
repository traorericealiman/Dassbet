import 'package:audioplayers/audioplayers.dart';
import 'settings_service.dart';

/// Centralise tous les effets sonores des jeux (Dassbet).
///
/// Chaque action a son propre son, chargé depuis `assets/sounds/`.
/// Plusieurs lecteurs sont utilisés en rotation pour permettre à deux
/// sons de se chevaucher légèrement (ex: une prise en chaîne) sans
/// se couper l'un l'autre.
class SoundService {
  SoundService._();

  static bool get _actif => SettingsService.sonActif.value;

  // Pool de lecteurs réutilisables (évite de recréer un AudioPlayer
  // à chaque son, ce qui serait coûteux).
  static final List<AudioPlayer> _pool =
      List.generate(4, (_) => AudioPlayer()..setReleaseMode(ReleaseMode.stop));
  static int _next = 0;

  static Future<void> _jouer(String fichier, {double volume = 1.0}) async {
    if (!_actif) return;
    try {
      final player = _pool[_next];
      _next = (_next + 1) % _pool.length;
      await player.stop();
      await player.setVolume(volume);
      await player.play(AssetSource('sounds/$fichier'));
    } catch (_) {
      // Best-effort : un son manqué ne doit jamais bloquer le jeu.
    }
  }

  /// Sélection d'une pièce / d'une case.
  static void selection() => _jouer('selection.wav', volume: 0.7);

  /// Déplacement simple (sans prise).
  static void coup() => _jouer('coup.wav');

  /// Vous capturez un pion adverse.
  static void prise() => _jouer('prise.wav');

  /// Vous capturez plusieurs pions en un seul coup (prise en chaîne).
  static void priseMultiple() => _jouer('prise_multiple.wav');

  /// L'adversaire vient de vous prendre un pion.
  static void priseSubie() => _jouer('prise_subie.wav');

  /// Un pion est promu en dame.
  static void dame() => _jouer('dame.wav');

  /// C'est à votre tour de jouer (détecté après le coup de l'adversaire).
  static void tour() => _jouer('tour.wav', volume: 0.6);

  /// Victoire d'une partie.
  static void victoire() => _jouer('victoire.wav');

  /// Défaite d'une partie.
  static void defaite() => _jouer('defaite.wav');

  /// Partie nulle.
  static void nulle() => _jouer('nulle.wav');

  /// Coup invalide / action refusée.
  static void erreur() => _jouer('erreur.wav', volume: 0.6);

  /// Notification générique de l'application (hors jeu).
  static void notification() => _jouer('notification.wav', volume: 0.6);
}
