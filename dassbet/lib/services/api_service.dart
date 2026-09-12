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

  static const String _baseUrl = 'http://192.168.2.155:5000';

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

  static Future<ApiResult<Map<String, dynamic>>> _patch(
    String endpoint,
    Map<String, dynamic> body, {
    bool authentifie = true,
  }) async {
    try {
      final headers =
          authentifie ? await _authHeaders() : _baseHeaders;
      final uri = Uri.parse('$_baseUrl$endpoint');

      final response = await http
          .patch(uri, headers: headers, body: jsonEncode(body))
          .timeout(_timeout);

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

  static Future<ApiResult<Map<String, dynamic>>> _delete(
    String endpoint, {
    bool authentifie = true,
  }) async {
    try {
      final headers =
          authentifie ? await _authHeaders() : _baseHeaders;
      final uri = Uri.parse('$_baseUrl$endpoint');

      final response =
          await http.delete(uri, headers: headers).timeout(_timeout);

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

  /// Récupère la liste des amis (relations acceptées) de l'utilisateur connecté.
  static Future<ApiResult<Map<String, dynamic>>> amis() async {
    return _get('/amis');
  }

  /// Invite un ami à jouer (crée une notification "demande_match" côté ami).
  static Future<ApiResult<Map<String, dynamic>>> inviterAmiJeu(
    String amitieId, {
    String? jeu,
  }) async {
    return _post(
      '/amis/$amitieId/inviter-jeu',
      {if (jeu != null && jeu.isNotEmpty) 'jeu': jeu},
      authentifie: true,
    );
  }

  // ── Mon compte ───────────────────────────────────────────────

  /// Modifie le nom d'utilisateur (prénom affiché).
  static Future<ApiResult<Map<String, dynamic>>> modifierPrenom(
      String prenom) async {
    final result =
        await _patch('/auth/profil', {'prenom': prenom.trim()});

    if (result.ok) {
      // Met à jour la session locale pour que le nouveau nom
      // s'affiche immédiatement partout dans l'app.
      final token = await AuthStorage.lireToken();
      final userId = await AuthStorage.lireUserId();
      final points = await AuthStorage.lirePoints();
      if (token != null && userId != null) {
        await AuthStorage.sauvegarderSession(
          token: token,
          userId: userId,
          prenom: prenom.trim(),
          points: points,
        );
      }
    }
    return result;
  }

  /// Change le mot de passe (exige l'ancien pour confirmation).
  static Future<ApiResult<Map<String, dynamic>>> changerMotDePasse({
    required String ancienMotDePasse,
    required String nouveauMotDePasse,
  }) async {
    if (nouveauMotDePasse.length < 6) {
      return const ApiResult.failure(
          'Le nouveau mot de passe doit contenir au moins 6 caractères.');
    }
    return _post('/auth/mot-de-passe', {
      'ancien_mot_de_passe': ancienMotDePasse,
      'nouveau_mot_de_passe': nouveauMotDePasse,
    }, authentifie: true);
  }

  // ── Notifications ───────────────────────────────────────────

  /// Récupère les notifications de l'utilisateur connecté (+ compteur non lues).
  static Future<ApiResult<Map<String, dynamic>>> notifications() async {
    return _get('/notifications');
  }

  /// Récupère uniquement le nombre de notifications non lues (léger, pour badge).
  static Future<ApiResult<Map<String, dynamic>>> compteurNotifications() async {
    return _get('/notifications/compteur');
  }

  /// Marque une notification comme lue.
  static Future<ApiResult<Map<String, dynamic>>> marquerNotificationLue(
      String id) async {
    return _post('/notifications/$id/lue', {}, authentifie: true);
  }

  /// Marque toutes les notifications comme lues.
  static Future<ApiResult<Map<String, dynamic>>> marquerToutesLues() async {
    return _post('/notifications/tout-lire', {}, authentifie: true);
  }

  /// Supprime une notification.
  static Future<ApiResult<Map<String, dynamic>>> supprimerNotification(
      String id) async {
    return _delete('/notifications/$id');
  }

  // ── Liens d'invitation entre amis ───────────────────────────

  /// Aperçu public d'un lien d'invitation (pas besoin d'être connecté).
  static Future<ApiResult<Map<String, dynamic>>> voirInvitation(String code) {
    return _get('/amis/invitation/$code', authentifie: false);
  }

  /// Rejoint (devient ami) via un lien/code d'invitation.
  static Future<ApiResult<Map<String, dynamic>>> rejoindreInvitation(
      String code) {
    return _post('/amis/invitation/$code/rejoindre', {}, authentifie: true);
  }

  // ── Jeu de dames ─────────────────────────────────────────────

  /// Crée une partie de dames contre le robot.
  static Future<ApiResult<Map<String, dynamic>>> damesCreerPartieRobot({
    required int mise,
    required String niveau,
  }) {
    return _post('/dames/robot', {'mise': mise, 'niveau': niveau},
        authentifie: true);
  }

  /// Invite un ami à jouer aux dames pour une mise donnée.
  static Future<ApiResult<Map<String, dynamic>>> damesInviterAmi({
    required String amitieId,
    required int mise,
  }) {
    return _post('/dames/amis/$amitieId/inviter', {'mise': mise},
        authentifie: true);
  }

  /// Accepte une invitation aux dames reçue d'un ami.
  static Future<ApiResult<Map<String, dynamic>>> damesAccepterInvitation(
      String partieId) {
    return _post('/dames/parties/$partieId/accepter', {}, authentifie: true);
  }

  /// Refuse une invitation aux dames reçue d'un ami.
  static Future<ApiResult<Map<String, dynamic>>> damesRefuserInvitation(
      String partieId) {
    return _post('/dames/parties/$partieId/refuser', {}, authentifie: true);
  }

  /// Annule une invitation aux dames envoyée (côté invitant), avant que
  /// l'invité n'ait répondu. Rembourse la mise.
  static Future<ApiResult<Map<String, dynamic>>> damesAnnulerInvitation(
      String partieId) {
    return _post('/dames/parties/$partieId/annuler', {}, authentifie: true);
  }

  /// Récupère l'état actuel d'une partie (plateau, tour, coups légaux…).
  static Future<ApiResult<Map<String, dynamic>>> damesEtatPartie(
      String partieId) {
    return _get('/dames/parties/$partieId');
  }

  /// Joue un coup (chemin complet, y compris les prises en chaîne).
  static Future<ApiResult<Map<String, dynamic>>> damesJouerCoup({
    required String partieId,
    required List<int> chemin,
  }) {
    return _post(
      '/dames/parties/$partieId/coup',
      {'chemin': chemin},
      authentifie: true,
    );
  }

  /// Abandonne une partie en cours.
  static Future<ApiResult<Map<String, dynamic>>> damesAbandonner(
      String partieId) {
    return _post('/dames/parties/$partieId/abandonner', {},
        authentifie: true);
  }

  /// Rejoint la file d'attente pour un adversaire aléatoire.
  static Future<ApiResult<Map<String, dynamic>>> damesRejoindreMatchmaking(
      int mise) {
    return _post('/dames/matchmaking/rejoindre', {'mise': mise},
        authentifie: true);
  }

  /// Quitte la file d'attente (et récupère sa mise).
  static Future<ApiResult<Map<String, dynamic>>> damesQuitterMatchmaking() {
    return _post('/dames/matchmaking/quitter', {}, authentifie: true);
  }

  /// Vérifie si un adversaire aléatoire a été trouvé.
  static Future<ApiResult<Map<String, dynamic>>> damesStatutMatchmaking() {
    return _get('/dames/matchmaking/statut');
  }

  // ── Jeu du Godé ───────────────────────────────────────────────

  /// Crée une partie de Godé contre le robot.
  static Future<ApiResult<Map<String, dynamic>>> godeCreerPartieRobot({
    required int mise,
  }) {
    return _post('/gode/robot', {'mise': mise}, authentifie: true);
  }

  /// Invite un ami à jouer au Godé pour une mise donnée.
  static Future<ApiResult<Map<String, dynamic>>> godeInviterAmi({
    required String amitieId,
    required int mise,
  }) {
    return _post('/gode/amis/$amitieId/inviter', {'mise': mise},
        authentifie: true);
  }

  /// Accepte une invitation au Godé reçue d'un ami.
  static Future<ApiResult<Map<String, dynamic>>> godeAccepterInvitation(
      String partieId) {
    return _post('/gode/parties/$partieId/accepter', {}, authentifie: true);
  }

  /// Refuse une invitation au Godé reçue d'un ami.
  static Future<ApiResult<Map<String, dynamic>>> godeRefuserInvitation(
      String partieId) {
    return _post('/gode/parties/$partieId/refuser', {}, authentifie: true);
  }

  /// Annule une invitation au Godé envoyée (côté invitant), avant que
  /// l'invité n'ait répondu. Rembourse la mise.
  static Future<ApiResult<Map<String, dynamic>>> godeAnnulerInvitation(
      String partieId) {
    return _post('/gode/parties/$partieId/annuler', {}, authentifie: true);
  }

  /// Récupère l'état actuel d'une partie de Godé.
  static Future<ApiResult<Map<String, dynamic>>> godeEtatPartie(
      String partieId) {
    return _get('/gode/parties/$partieId');
  }

  /// Lance les 2 dés pour le joueur connecté.
  static Future<ApiResult<Map<String, dynamic>>> godeLancer(
      String partieId) {
    return _post('/gode/parties/$partieId/lancer', {}, authentifie: true);
  }

  /// Abandonne une partie de Godé en cours.
  static Future<ApiResult<Map<String, dynamic>>> godeAbandonner(
      String partieId) {
    return _post('/gode/parties/$partieId/abandonner', {},
        authentifie: true);
  }

  /// Rejoint la file d'attente pour un adversaire aléatoire au Godé.
  static Future<ApiResult<Map<String, dynamic>>> godeRejoindreMatchmaking(
      int mise) {
    return _post('/gode/matchmaking/rejoindre', {'mise': mise},
        authentifie: true);
  }

  /// Quitte la file d'attente du Godé (et récupère sa mise).
  static Future<ApiResult<Map<String, dynamic>>> godeQuitterMatchmaking() {
    return _post('/gode/matchmaking/quitter', {}, authentifie: true);
  }

  /// Vérifie si un adversaire aléatoire a été trouvé au Godé.
  static Future<ApiResult<Map<String, dynamic>>> godeStatutMatchmaking() {
    return _get('/gode/matchmaking/statut');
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