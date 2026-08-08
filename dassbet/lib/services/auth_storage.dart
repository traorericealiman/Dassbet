import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Gère le stockage sécurisé de la session (token JWT + données profil).
///
/// - Sur Android : chiffré via Android Keystore (AES-256 GCM).
/// - Sur iOS     : stocké dans le Keychain.
/// - Sur web     : chiffré via Web Crypto API.
///
/// ⚠️  N'utilisez JAMAIS SharedPreferences pour un token JWT.
class AuthStorage {
  AuthStorage._(); // Non instanciable

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true, // AES-256 via Keystore
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  // Clés de stockage — privées pour éviter les fautes de frappe
  static const _kToken   = 'dassbet_access_token';
  static const _kUserId  = 'dassbet_user_id';
  static const _kPrenom  = 'dassbet_prenom';
  static const _kPoints  = 'dassbet_points';

  // ── Écriture ──────────────────────────────────────────────────

  static Future<void> sauvegarderSession({
    required String token,
    required String userId,
    required String prenom,
    required int points,
  }) async {
    try {
      // ⚠️ Écriture SÉQUENTIELLE (pas de Future.wait) : sur Flutter Web,
      // flutter_secure_storage chiffre chaque valeur via une clé AES
      // partagée (Web Crypto). Des écritures concurrentes se marchent
      // dessus et corrompent cette clé → "OperationError" au déchiffrement
      // ensuite, même après une reconnexion réussie.
      await _storage.write(key: _kToken, value: token);
      await _storage.write(key: _kUserId, value: userId);
      await _storage.write(key: _kPrenom, value: prenom);
      await _storage.write(key: _kPoints, value: points.toString());
    } catch (_) {
      // En cas d'erreur partielle, on préfère une session propre
      await supprimerSession();
      rethrow;
    }
  }

  // ── Lecture ───────────────────────────────────────────────────

  /// Lecture défensive : si le déchiffrement échoue (stockage corrompu,
  /// ex. "OperationError" sur le web), on vide la session au lieu de
  /// faire planter l'appli à chaque lecture.
  static Future<String?> _lireSecurise(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      await supprimerSession();
      return null;
    }
  }

  static Future<String?> lireToken() => _lireSecurise(_kToken);

  static Future<String?> lireUserId() => _lireSecurise(_kUserId);

  static Future<String?> lirePrenom() => _lireSecurise(_kPrenom);

  static Future<int> lirePoints() async {
    final v = await _lireSecurise(_kPoints);
    return int.tryParse(v ?? '') ?? 0;
  }

  /// Retourne true si une session existe (token présent).
  static Future<bool> estConnecte() async {
    final token = await lireToken();
    return token != null && token.isNotEmpty;
  }

  // ── Suppression ───────────────────────────────────────────────

  /// Supprime toutes les données de session (déconnexion).
  static Future<void> supprimerSession() async {
    try {
      await _storage.delete(key: _kToken);
      await _storage.delete(key: _kUserId);
      await _storage.delete(key: _kPrenom);
      await _storage.delete(key: _kPoints);
    } catch (_) {
      // Suppression best-effort : on ne bloque jamais la déconnexion
    }
  }
}
