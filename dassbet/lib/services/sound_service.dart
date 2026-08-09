import 'package:flutter/services.dart';
import 'settings_service.dart';

/// Centralise les retours sonores des jeux (coup joué, victoire, défaite…).
///
/// NOTE IMPLÉMENTATION : pour rester léger et fonctionner sans aucun
/// fichier audio à embarquer, ce service s'appuie sur les sons système
/// (SystemSound) et le retour haptique. Pour passer à de vrais effets
/// sonores personnalisés (ex: "clic.mp3", "victoire.mp3"), il suffira
/// d'ajouter le package `audioplayers`, de déposer les fichiers dans
/// `assets/sounds/` et de remplacer le corps de chaque méthode ci-dessous
/// par un appel à AudioPlayer — le reste de l'app (les appels à
/// SoundService.xxx()) n'aura pas à changer.
class SoundService {
  SoundService._();

  static bool get _actif => SettingsService.sonActif.value;

  /// Coup joué (pion déplacé, carte posée, etc.)
  static void coup() {
    if (!_actif) return;
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.lightImpact();
  }

  /// Sélection d'une case / d'un élément.
  static void selection() {
    if (!_actif) return;
    HapticFeedback.selectionClick();
  }

  /// Victoire d'une partie.
  static void victoire() {
    if (!_actif) return;
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.mediumImpact();
  }

  /// Défaite d'une partie.
  static void defaite() {
    if (!_actif) return;
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.heavyImpact();
  }

  /// Partie nulle.
  static void nulle() {
    if (!_actif) return;
    SystemSound.play(SystemSoundType.click);
  }

  /// Notification reçue / bouton important.
  static void notification() {
    if (!_actif) return;
    SystemSound.play(SystemSoundType.alert);
  }

  /// Erreur (coup invalide, action refusée…)
  static void erreur() {
    if (!_actif) return;
    HapticFeedback.vibrate();
  }
}
