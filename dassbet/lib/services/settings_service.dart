import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Gère les préférences locales de l'appareil (non sensibles).
///
/// Contrairement à [AuthStorage] (token, identité), ces réglages
/// n'ont pas besoin de chiffrement : ils sont stockés via
/// SharedPreferences et lus une seule fois au démarrage.
class SettingsService {
  SettingsService._();

  static const _kSonActif = 'dassbet_son_actif';

  /// Notifie l'UI (ex: interrupteur dans les paramètres) à chaque
  /// changement, sans avoir à recharger tout l'écran.
  static final ValueNotifier<bool> sonActif = ValueNotifier<bool>(true);

  static bool _initialise = false;

  /// À appeler une fois au démarrage de l'app (ex: dans main()).
  static Future<void> charger() async {
    if (_initialise) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      sonActif.value = prefs.getBool(_kSonActif) ?? true;
    } catch (_) {
      // Best-effort : si SharedPreferences échoue, on garde la valeur par défaut
    }
    _initialise = true;
  }

  static Future<void> definirSonActif(bool actif) async {
    sonActif.value = actif;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kSonActif, actif);
    } catch (_) {
      // Best-effort : la préférence reste active pour la session en cours
    }
  }
}
