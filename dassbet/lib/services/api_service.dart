import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'auth_storage.dart';

/// Résultat d'un appel API — succès ou erreur typée.
class ApiResult<T> {
  final T? data;
  final String? erreur;
  bool get ok => erreur == null;

  const ApiResult.success(this.data) : erreur = null;
  const ApiResult.failure(this.erreur) : data = null;
}

class ApiService {
  // ── URL de base ──────────────────────────────────────────────
  // En dev local : http://10.0.2.2:5000 (émulateur Android) ou http://localhost:5000 (web/iOS sim)
  // En prod : remplacez par votre domaine HTTPS.
  static const String _baseUrl = kDebugMode
      ? 'http://127.0.0.1:5000' // émulateur Android ↔ localhost
      : 'https://api.dassbet.com'; // prod HTTPS obligatoire

  static const Duration _timeout = Duration(seconds: 15);

  // ── Headers de base ──────────────────────────────────────────
  static Map<String, String> get _baseHeaders => {
        'Content-Type': 'application/json; charset=UTF-8',
        'Accept': 'application/json',
        'X-App-Version': '1.0.0',
      };

  /// Headers avec JWT (routes protégées).
  static Future<Map<String, String>> _authHeaders() async {
    final token = await AuthStorage.lireToken();
    if (token == null) throw const _AuthException('Non authentifié');
    return {
      ..._baseHeaders,
      'Authorization': 'Bearer $token',
    };
  }

  // ── Méthodes HTTP génériques ─────────────────────────────────

  static Future<ApiResult<Map<String, dynamic>>> _post(
    String endpoint,
    Map<String, dynamic> body, {
    bool authentifie = false,
  }) async {
    try {
      final headers =
          authentifie ? await _authHeaders() : _baseHeaders;
      final uri = Uri.parse('$_baseUrl$endpoint');

      final response = await http
          .post(uri, headers: headers, body: jsonEncode(body))
          .timeout(_timeout);

      return _traiterReponse(response);
    } on _AuthException catch (e) {
      return ApiResult.failure(e.message);
    } on SocketException {
      return const ApiResult.failure(
          'Pas de connexion internet. Vérifiez votre réseau.');
    } on HttpException {
      return const ApiResult.failure('Erreur réseau inattendue.');
    } catch (e) {
      // En prod on log l'erreur réelle, mais on renvoie un message générique
      debugPrint('[ApiService] Erreur: $e');
      return const ApiResult.failure(
          'Une erreur inattendue est survenue. Réessayez.');
    }
  }

  static Future<ApiResult<Map<String, dynamic>>> _get(
    String endpoint, {
    bool authentifie = true,
  }) async {
    try {
      final headers =
          authentifie ? await _authHeaders() : _baseHeaders;
      final uri = Uri.parse('$_baseUrl$endpoint');

      final response =
          await http.get(uri, headers: headers).timeout(_timeout);

      return _traiterReponse(response);
    } on _AuthException catch (e) {
      return ApiResult.failure(e.message);
    } on SocketException {
      return const ApiResult.failure(
          'Pas de connexion internet. Vérifiez votre réseau.');
    } catch (e) {
      debugPrint('[ApiService] Erreur: $e');
      return const ApiResult.failure(
          'Une erreur inattendue est survenue. Réessayez.');
    }
  }

  /// Parse la réponse HTTP et normalise les erreurs.
  static ApiResult<Map<String, dynamic>> _traiterReponse(
      http.Response response) {
    Map<String, dynamic> json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } catch (_) {
      return const ApiResult.failure(
          'Réponse du serveur invalide. Réessayez.');
    }

    switch (response.statusCode) {
      case 200:
      case 201:
        return ApiResult.success(json);
      case 400:
        return ApiResult.failure(
            json['erreur'] as String? ?? 'Données invalides.');
      case 401:
        // Token expiré → on vide le stockage
        AuthStorage.supprimerSession();
        return ApiResult.failure(
            json['erreur'] as String? ?? 'Session expirée. Reconnectez-vous.');
      case 409:
        return ApiResult.failure(
            json['erreur'] as String? ?? 'Conflit de données.');
      case 422:
        return ApiResult.failure(
            json['erreur'] as String? ?? 'Données non traitables.');
      case 429:
        return const ApiResult.failure(
            'Trop de tentatives. Attendez quelques secondes.');
      case 500:
      case 502:
      case 503:
        // On n'expose PAS le message serveur en prod (il peut contenir des infos sensibles)
        return const ApiResult.failure(
            'Le serveur rencontre un problème. Réessayez dans un instant.');
      default:
        return ApiResult.failure(
            'Erreur inattendue (code ${response.statusCode}).');
    }
  }

  // ── Routes publiques ─────────────────────────────────────────

  /// Inscrit un nouvel utilisateur et stocke le token.
  static Future<ApiResult<Map<String, dynamic>>> inscription({
    required String prenom,
    required String genre,
    required String dateNaissance,
    required String telephone,
    required String motDePasse,
  }) async {
    // Validation côté client (défense en profondeur)
    final errClient = _validerInscription(
      telephone: telephone,
      motDePasse: motDePasse,
      dateNaissance: dateNaissance,
    );
    if (errClient != null) return ApiResult.failure(errClient);

    final result = await _post('/auth/inscription', {
      'prenom': prenom.trim(),
      'genre': genre.trim().toLowerCase(),
      'date_naissance': dateNaissance.trim(),
      'telephone': telephone.trim(),
      'mot_de_passe': motDePasse,
    });

    if (result.ok && result.data != null) {
      await _sauvegarderSession(result.data!);
    }
    return result;
  }

  /// Connecte un utilisateur et stocke le token.
  static Future<ApiResult<Map<String, dynamic>>> connexion({
    required String telephone,
    required String motDePasse,
  }) async {
    if (telephone.trim().isEmpty || motDePasse.isEmpty) {
      return const ApiResult.failure('Téléphone et mot de passe requis.');
    }

    final result = await _post('/auth/connexion', {
      'telephone': telephone.trim(),
      'mot_de_passe': motDePasse,
    });

    if (result.ok && result.data != null) {
      await _sauvegarderSession(result.data!);
    }
    return result;
  }

  // ── Routes protégées ─────────────────────────────────────────

  /// Récupère le profil de l'utilisateur connecté.
  static Future<ApiResult<Map<String, dynamic>>> profil() async {
    return _get('/auth/profil');
  }

  /// Déconnecte et vide la session locale.
  static Future<void> deconnexion() async {
    // Appel serveur best-effort (on ne bloque pas si réseau KO)
    try {
      await _post('/auth/deconnexion', {}, authentifie: true)
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
    // Toujours vider localement
    await AuthStorage.supprimerSession();
  }

  // ── Helpers privés ───────────────────────────────────────────

  static Future<void> _sauvegarderSession(
      Map<String, dynamic> data) async {
    final token = data['access_token'] as String?;
    final userId = data['user_id'] as String?;
    final prenom = data['prenom'] as String?;
    final points = data['points'] as int?;

    if (token != null && userId != null) {
      await AuthStorage.sauvegarderSession(
        token: token,
        userId: userId,
        prenom: prenom ?? '',
        points: points ?? 0,
      );
    }
  }

  /// Validation locale minimale (le backend revalide côté serveur).
  static String? _validerInscription({
    required String telephone,
    required String motDePasse,
    required String dateNaissance,
  }) {
    final telRegex = RegExp(r'^(01|05|07)\d{8}$');
    if (!telRegex.hasMatch(telephone.trim())) {
      return 'Numéro invalide (format : 01/05/07 + 8 chiffres)';
    }
    if (motDePasse.length < 6) {
      return 'Mot de passe trop court (minimum 6 caractères)';
    }
    final dateRegex = RegExp(r'^\d{2}/\d{2}/\d{4}$');
    if (!dateRegex.hasMatch(dateNaissance.trim())) {
      return 'Date invalide (format : JJ/MM/AAAA)';
    }
    return null;
  }
}

class _AuthException implements Exception {
  final String message;
  const _AuthException(this.message);
}
