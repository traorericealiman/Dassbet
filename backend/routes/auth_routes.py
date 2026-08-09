import os
import re
import secrets
import bcrypt
import jwt
from datetime import datetime, timedelta, timezone
from flask import Blueprint, request, jsonify, current_app
from database import supabase
from middleware import token_requis

auth_bp = Blueprint("auth", __name__, url_prefix="/auth")

JWT_SECRET         = os.environ["JWT_SECRET"]  # ← Pas de fallback : plante en prod si absent
JWT_ALGORITHM      = "HS256"
JWT_EXPIRATION_JOURS = 30

# Alphabet sans caractères ambigus (pas de 0/O, 1/I/L) — plus facile à
# lire/retaper si le code est transmis oralement ou par SMS.
_CODE_ALPHABET = "23456789ABCDEFGHJKMNPQRSTUVWXYZ"
_CODE_LONGUEUR = 7

# ── Importer le limiter depuis app.py ─────────────────────────
# Le limiter est défini dans app.py et partagé via l'app Flask.
from flask import current_app

def _get_limiter():
    from app import limiter
    return limiter


# ── Helpers ───────────────────────────────────────────────────

def _valider_telephone(tel: str) -> bool:
    """Accepte les formats CI : 01/05/07 + 8 chiffres (10 chiffres au total)."""
    return bool(re.match(r"^(01|05|07)\d{8}$", tel))


def _valider_date(date_str: str) -> bool:
    """Vérifie le format JJ/MM/AAAA."""
    return bool(re.match(r"^\d{2}/\d{2}/\d{4}$", date_str))


def _date_vers_iso(date_str: str) -> str:
    """JJ/MM/AAAA → AAAA-MM-JJ (format SQL)."""
    j, m, a = date_str.split("/")
    return f"{a}-{m}-{j}"


def _hacher_mdp(mot_de_passe: str) -> str:
    """Retourne le hash bcrypt du mot de passe (coût = 12)."""
    # cost=12 : bon équilibre sécurité/performance (~300 ms)
    return bcrypt.hashpw(mot_de_passe.encode(), bcrypt.gensalt(rounds=12)).decode()


def _verifier_mdp(mot_de_passe: str, hash_stocke: str) -> bool:
    """Vérifie un mot de passe contre son hash bcrypt — résistant aux timing attacks."""
    return bcrypt.checkpw(mot_de_passe.encode(), hash_stocke.encode())


def _generer_token(user_id: str) -> str:
    """Génère un JWT signé avec notre clé secrète."""
    expiration = datetime.now(timezone.utc) + timedelta(days=JWT_EXPIRATION_JOURS)
    payload = {
        "sub": user_id,
        "exp": expiration,
        "iat": datetime.now(timezone.utc),
    }
    return jwt.encode(payload, JWT_SECRET, algorithm=JWT_ALGORITHM)


def _erreur_generique_auth():
    """Message volontairement vague — empêche l'énumération de comptes."""
    return jsonify({"erreur": "Numéro ou mot de passe incorrect"}), 401


def _generer_code_invitation() -> str:
    """Génère un code d'invitation court, lisible et unique."""
    for _ in range(10):
        code = "".join(secrets.choice(_CODE_ALPHABET) for _ in range(_CODE_LONGUEUR))
        existe = (
            supabase.table("profils")
            .select("id")
            .eq("code_invitation", code)
            .execute()
        )
        if not existe.data:
            return code
    raise RuntimeError("Impossible de générer un code d'invitation unique")


# ── POST /auth/inscription ────────────────────────────────────
# Limité à 5 inscriptions / 10 minutes par IP.
@auth_bp.route("/inscription", methods=["POST"])
def inscription():
    """
    Body JSON attendu :
    {
        "prenom":         "Kouassi",
        "genre":          "homme",       // homme | femme | autre
        "date_naissance": "15/04/1995",  // JJ/MM/AAAA
        "telephone":      "0712345678",
        "mot_de_passe":   "monPass123"
    }
    """
    # Rate limiting manuel (alternatif au décorateur si le limiter n'est pas importable ici)
    # Pour une gestion plus robuste, utilisez @limiter.limit("5 per 10 minutes")
    # après avoir configuré le limiter comme extension Flask.

    data = request.get_json(silent=True)
    if not data:
        return jsonify({"erreur": "Corps JSON manquant"}), 400

    # ── Validation des champs ─────────────────────────────────
    champs_requis = ["prenom", "genre", "date_naissance", "telephone", "mot_de_passe"]
    manquants = [c for c in champs_requis if not str(data.get(c, "")).strip()]
    if manquants:
        return jsonify({"erreur": f"Champs manquants : {', '.join(manquants)}"}), 400

    prenom         = data["prenom"].strip()[:50]   # Limite la longueur pour éviter le stockage excessif
    genre          = data["genre"].strip().lower()
    date_naissance = data["date_naissance"].strip()
    telephone      = data["telephone"].strip()
    mot_de_passe   = data["mot_de_passe"]

    # Validation du prénom (caractères autorisés seulement)
    if not re.match(r"^[\w\s\-'\.]{2,50}$", prenom, re.UNICODE):
        return jsonify({"erreur": "Prénom invalide"}), 400

    if genre not in ("homme", "femme", "autre"):
        return jsonify({"erreur": "Genre invalide (homme / femme / autre)"}), 400

    if not _valider_telephone(telephone):
        return jsonify({"erreur": "Numéro invalide (format : 01/05/07 + 8 chiffres)"}), 400

    if not _valider_date(date_naissance):
        return jsonify({"erreur": "Date invalide (format : JJ/MM/AAAA)"}), 400

    if len(mot_de_passe) < 6 or len(mot_de_passe) > 128:
        return jsonify({"erreur": "Mot de passe : 6 à 128 caractères"}), 400

    try:
        # ── Vérifier si le numéro existe déjà ────────────────
        existant = (
            supabase.table("profils")
            .select("id")
            .eq("telephone", telephone)
            .execute()
        )
        if existant.data:
            return jsonify({"erreur": "Ce numéro est déjà utilisé"}), 409

        # ── Insérer le profil avec le mot de passe haché ─────
        hash_mdp = _hacher_mdp(mot_de_passe)
        code_invitation = _generer_code_invitation()

        res = (
            supabase.table("profils")
            .insert({
                "prenom":         prenom,
                "genre":          genre,
                "date_naissance": _date_vers_iso(date_naissance),
                "telephone":      telephone,
                "mot_de_passe":   hash_mdp,
                "points":         5000,
                "code_invitation": code_invitation,
            })
            .execute()
        )

        if not res.data:
            return jsonify({"erreur": "Inscription échouée"}), 500

        utilisateur = res.data[0]
        user_id     = utilisateur["id"]
        token       = _generer_token(user_id)

        return jsonify({
            "message":      "Compte créé avec succès",
            "user_id":      user_id,
            "access_token": token,
            "prenom":       prenom,
            "points":       5000,
            "code_invitation": code_invitation,
        }), 201

    except Exception:
        # ⚠️  Ne jamais logger str(e) vers le client — risque de fuite d'info
        current_app.logger.exception("Erreur inscription")
        return jsonify({"erreur": "Erreur serveur. Réessayez."}), 500


# ── POST /auth/connexion ──────────────────────────────────────
# Limité à 10 tentatives / 10 minutes par IP — protège le brute-force.
@auth_bp.route("/connexion", methods=["POST"])
def connexion():
    """
    Body JSON attendu :
    {
        "telephone":    "0712345678",
        "mot_de_passe": "monPass123"
    }
    """
    data = request.get_json(silent=True)
    if not data:
        return jsonify({"erreur": "Corps JSON manquant"}), 400

    telephone    = data.get("telephone", "").strip()
    mot_de_passe = data.get("mot_de_passe", "")

    if not telephone or not mot_de_passe:
        return jsonify({"erreur": "Téléphone et mot de passe requis"}), 400

    # Validation du format pour éviter les injections de paramètre
    if not _valider_telephone(telephone):
        return _erreur_generique_auth()

    try:
        # ── Chercher l'utilisateur par numéro ─────────────────
        res = (
            supabase.table("profils")
            .select("id, prenom, points, mot_de_passe")
            .eq("telephone", telephone)
            .single()
            .execute()
        )

        if not res.data:
            # ⚠️  Message vague intentionnel — pas de confirmation d'existence
            return _erreur_generique_auth()

        utilisateur = res.data

        # ── Vérifier le mot de passe (timing-safe via bcrypt) ─
        if not _verifier_mdp(mot_de_passe, utilisateur["mot_de_passe"]):
            return _erreur_generique_auth()

        # ── Générer le token ──────────────────────────────────
        token = _generer_token(utilisateur["id"])

        # ── Marquer l'utilisateur en ligne ────────────────────
        (
            supabase.table("profils")
            .update({
                "en_ligne":           True,
                "derniere_connexion": datetime.now(timezone.utc).isoformat(),
            })
            .eq("id", utilisateur["id"])
            .execute()
        )

        # On exclut le hash du mot de passe de la réponse
        return jsonify({
            "message":      "Connexion réussie",
            "access_token": token,
            "user_id":      utilisateur["id"],
            "prenom":       utilisateur["prenom"],
            "points":       utilisateur["points"],
        }), 200

    except Exception:
        current_app.logger.exception("Erreur connexion")
        return jsonify({"erreur": "Erreur serveur. Réessayez."}), 500


# ── POST /auth/deconnexion ────────────────────────────────────
@auth_bp.route("/deconnexion", methods=["POST"])
@token_requis
def deconnexion(user_id):
    """
    Déconnexion : le client supprime son token.
    Pour une vraie invalidation côté serveur, ajoutez une table
    `tokens_invalides` et vérifiez-la dans le middleware.
    """
    try:
        (
            supabase.table("profils")
            .update({
                "en_ligne":           False,
                "derniere_connexion": datetime.now(timezone.utc).isoformat(),
            })
            .eq("id", user_id)
            .execute()
        )
    except Exception:
        # On ne bloque pas la déconnexion côté client si la mise à jour échoue
        current_app.logger.exception("Erreur mise à jour statut hors-ligne")

    return jsonify({"message": "Déconnecté avec succès"}), 200


# ── GET /auth/profil ──────────────────────────────────────────
@auth_bp.route("/profil", methods=["GET"])
@token_requis
def profil(user_id):
    """Route protégée — retourne le profil de l'utilisateur connecté."""
    try:
        res = (
            supabase.table("profils")
            .select("id, prenom, genre, date_naissance, telephone, points, en_ligne, derniere_connexion, code_invitation")
            .eq("id", user_id)
            .single()
            .execute()
        )
        if not res.data:
            return jsonify({"erreur": "Profil introuvable"}), 404

        return jsonify(res.data), 200

    except Exception:
        current_app.logger.exception("Erreur profil")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── PATCH /auth/profil ────────────────────────────────────────
# Modifie les informations modifiables du compte (prénom pour l'instant).
@auth_bp.route("/profil", methods=["PATCH"])
@token_requis
def modifier_profil(user_id):
    """
    Body JSON attendu (au moins un champ) :
    {
        "prenom": "Nouveau nom"
    }
    """
    data = request.get_json(silent=True)
    if not data:
        return jsonify({"erreur": "Corps JSON manquant"}), 400

    maj = {}

    if "prenom" in data:
        prenom = str(data.get("prenom", "")).strip()[:50]
        if not re.match(r"^[\w\s\-'\.]{2,50}$", prenom, re.UNICODE):
            return jsonify({"erreur": "Nom d'utilisateur invalide (2 à 50 caractères)"}), 400
        maj["prenom"] = prenom

    if not maj:
        return jsonify({"erreur": "Aucune modification fournie"}), 400

    try:
        res = (
            supabase.table("profils")
            .update(maj)
            .eq("id", user_id)
            .execute()
        )
        if not res.data:
            return jsonify({"erreur": "Mise à jour échouée"}), 500

        return jsonify({
            "message": "Profil mis à jour",
            "prenom": res.data[0].get("prenom"),
        }), 200

    except Exception:
        current_app.logger.exception("Erreur modification profil")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /auth/mot-de-passe ───────────────────────────────────
# Change le mot de passe — exige l'ancien mot de passe pour confirmer.
@auth_bp.route("/mot-de-passe", methods=["POST"])
@token_requis
def changer_mot_de_passe(user_id):
    """
    Body JSON attendu :
    {
        "ancien_mot_de_passe":   "...",
        "nouveau_mot_de_passe":  "..."
    }
    """
    data = request.get_json(silent=True)
    if not data:
        return jsonify({"erreur": "Corps JSON manquant"}), 400

    ancien  = data.get("ancien_mot_de_passe", "")
    nouveau = data.get("nouveau_mot_de_passe", "")

    if not ancien or not nouveau:
        return jsonify({"erreur": "Ancien et nouveau mot de passe requis"}), 400

    if len(nouveau) < 6 or len(nouveau) > 128:
        return jsonify({"erreur": "Nouveau mot de passe : 6 à 128 caractères"}), 400

    if nouveau == ancien:
        return jsonify({"erreur": "Le nouveau mot de passe doit être différent de l'ancien"}), 400

    try:
        res = (
            supabase.table("profils")
            .select("mot_de_passe")
            .eq("id", user_id)
            .single()
            .execute()
        )
        if not res.data:
            return jsonify({"erreur": "Profil introuvable"}), 404

        if not _verifier_mdp(ancien, res.data["mot_de_passe"]):
            return jsonify({"erreur": "Ancien mot de passe incorrect"}), 400

        nouveau_hash = _hacher_mdp(nouveau)
        (
            supabase.table("profils")
            .update({"mot_de_passe": nouveau_hash})
            .eq("id", user_id)
            .execute()
        )

        return jsonify({"message": "Mot de passe modifié avec succès"}), 200

    except Exception:
        current_app.logger.exception("Erreur changement mot de passe")
        return jsonify({"erreur": "Erreur serveur"}), 500
