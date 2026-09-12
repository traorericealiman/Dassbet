import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'settings_service.dart';

/// Centralise les retours sonores des jeux (coup joué, prise, victoire…).
///
/// Chaque appel crée un lecteur léger et jetable : cela permet à
/// plusieurs sons de se superposer sans se couper (ex : "prise" suivi
/// très vite de "tour"), contrairement à un lecteur unique partagé.
class SoundService {
  SoundService._();

  static bool get _actif => SettingsService.sonActif.value;

  static void _jouer(String fichier, {double volume = 1.0}) {
    if (!_actif) return;
    () async {
      try {
        final player = AudioPlayer()
          ..setReleaseMode(ReleaseMode.release)
          ..setPlayerMode(PlayerMode.lowLatency)
          ..setVolume(volume);
        player.onPlayerComplete.listen((_) => player.dispose());
        // Filet de sécurité : si "complete" ne se déclenche jamais.
        unawaited(Future.delayed(const Duration(seconds: 4), () {
          player.dispose();
        }));
        await player.play(AssetSource('sounds/$fichier'));
      } catch (_) {
        // Best-effort : un son manqué ne doit jamais casser le jeu.
      }
    }();
  }

  /// Coup joué (déplacement simple, sans prise).
  static void coup() {
    _jouer('coup.wav');
    HapticFeedback.lightImpact();
  }

  /// Vous capturez une pièce adverse (une seule prise).
  static void prise() {
    _jouer('prise.wav');
    HapticFeedback.mediumImpact();
  }

  /// Vous capturez plusieurs pièces en une chaîne de prises.
  static void priseMultiple() {
    _jouer('prise_multiple.wav');
    HapticFeedback.mediumImpact();
  }

  /// Une (ou plusieurs) de vos pièces vient d'être prise par
  /// l'adversaire ou le robot.
  static void priseSubie() {
    _jouer('prise_subie.wav');
    HapticFeedback.heavyImpact();
  }

  /// Une pièce est promue dame.
  static void dame() {
    _jouer('dame.wav');
    HapticFeedback.mediumImpact();
  }

  /// C'est maintenant à votre tour de jouer.
  static void tour() {
    _jouer('tour.wav', volume: 0.8);
  }

  /// Sélection d'une case / d'un élément.
  static void selection() {
    if (!_actif) return;
    HapticFeedback.selectionClick();
  }

  /// Victoire d'une partie.
  static void victoire() {
    _jouer('victoire.wav');
    HapticFeedback.mediumImpact();
  }

  /// Défaite d'une partie.
  static void defaite() {
    _jouer('defaite.wav');
    HapticFeedback.heavyImpact();
  }

  /// Partie nulle.
  static void nulle() {
    _jouer('nulle.wav');
  }

  /// Notification reçue / événement important.
  static void notification() {
    _jouer('notification.wav');
  }

  /// Erreur (coup invalide, action refusée…)
  static void erreur() {
    _jouer('erreur.wav');
    HapticFeedback.vibrate();
  }
}
