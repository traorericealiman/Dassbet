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
    // Écriture atomique — si une clé échoue, on vide tout
    try {
      await Future.wait([
        _storage.write(key: _kToken,  value: token),
        _storage.write(key: _kUserId, value: userId),
        _storage.write(key: _kPrenom, value: prenom),
        _storage.write(key: _kPoints, value: points.toString()),
      ]);
    } catch (_) {
      // En cas d'erreur partielle, on préfère une session propre
      await supprimerSession();
      rethrow;
    }
  }

  // ── Lecture ───────────────────────────────────────────────────

  static Future<String?> lireToken() => _storage.read(key: _kToken);

  static Future<String?> lireUserId() => _storage.read(key: _kUserId);

  static Future<String?> lirePrenom() => _storage.read(key: _kPrenom);

  static Future<int> lirePoints() async {
    final v = await _storage.read(key: _kPoints);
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
    await Future.wait([
      _storage.delete(key: _kToken),
      _storage.delete(key: _kUserId),
      _storage.delete(key: _kPrenom),
      _storage.delete(key: _kPoints),
    ]);
  }
}
