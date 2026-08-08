from datetime import datetime, timezone
from flask import Blueprint, request, jsonify, current_app
from database import supabase
from middleware import token_requis
from routes.notifications_routes import creer_notification

amis_bp = Blueprint("amis", __name__, url_prefix="/amis")


# ── Helper ────────────────────────────────────────────────────
def _autre_id(relation: dict, user_id: str) -> str:
    """Retourne l'id de l'autre profil dans une relation d'amitié."""
    return (
        relation["destinataire_id"]
        if relation["demandeur_id"] == user_id
        else relation["demandeur_id"]
    )


def _prenom_de(profil_id: str) -> str:
    """Récupère le prénom d'un profil (utilisé pour composer les notifications)."""
    try:
        res = (
            supabase.table("profils")
            .select("prenom")
            .eq("id", profil_id)
            .single()
            .execute()
        )
        return res.data["prenom"] if res.data else "Un utilisateur"
    except Exception:
        return "Un utilisateur"


# ── GET /amis ────────────────────────────────────────────────
# Liste des amis (relations acceptées) de l'utilisateur connecté,
# avec leur statut en ligne / dernière connexion.
@amis_bp.route("", methods=["GET"])
@token_requis
def liste_amis(user_id):
    try:
        res = (
            supabase.table("amis")
            .select("id, demandeur_id, destinataire_id")
            .eq("statut", "accepte")
            .or_(f"demandeur_id.eq.{user_id},destinataire_id.eq.{user_id}")
            .execute()
        )

        relations = res.data or []
        if not relations:
            return jsonify({"amis": []}), 200

        ids_amis = [_autre_id(r, user_id) for r in relations]

        profils_res = (
            supabase.table("profils")
            .select("id, prenom, en_ligne, derniere_connexion")
            .in_("id", ids_amis)
            .execute()
        )

        # id de la relation d'amitié, utile pour les actions (retirer, bloquer)
        relation_par_ami = {_autre_id(r, user_id): r["id"] for r in relations}

        amis = [
            {
                "amitie_id":          relation_par_ami.get(p["id"]),
                "id":                 p["id"],
                "prenom":             p["prenom"],
                "en_ligne":           p["en_ligne"],
                "derniere_connexion": p["derniere_connexion"],
            }
            for p in (profils_res.data or [])
        ]

        # Amis en ligne d'abord
        amis.sort(key=lambda a: a["en_ligne"], reverse=True)

        return jsonify({"amis": amis}), 200

    except Exception:
        current_app.logger.exception("Erreur liste amis")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── GET /amis/demandes ───────────────────────────────────────
# Demandes d'ami en attente reçues par l'utilisateur connecté.
@amis_bp.route("/demandes", methods=["GET"])
@token_requis
def demandes_recues(user_id):
    try:
        res = (
            supabase.table("amis")
            .select("id, demandeur_id, created_at")
            .eq("destinataire_id", user_id)
            .eq("statut", "en_attente")
            .execute()
        )
        relations = res.data or []
        if not relations:
            return jsonify({"demandes": []}), 200

        ids_demandeurs = [r["demandeur_id"] for r in relations]
        profils_res = (
            supabase.table("profils")
            .select("id, prenom")
            .in_("id", ids_demandeurs)
            .execute()
        )
        prenoms = {p["id"]: p["prenom"] for p in (profils_res.data or [])}

        demandes = [
            {
                "amitie_id":  r["id"],
                "demandeur_id": r["demandeur_id"],
                "prenom":     prenoms.get(r["demandeur_id"]),
                "created_at": r["created_at"],
            }
            for r in relations
        ]

        return jsonify({"demandes": demandes}), 200

    except Exception:
        current_app.logger.exception("Erreur demandes reçues")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /amis/demande ───────────────────────────────────────
# Body JSON : { "destinataire_id": "<uuid>" }
@amis_bp.route("/demande", methods=["POST"])
@token_requis
def envoyer_demande(user_id):
    data = request.get_json(silent=True) or {}
    destinataire_id = data.get("destinataire_id", "").strip()

    if not destinataire_id:
        return jsonify({"erreur": "destinataire_id requis"}), 400

    if destinataire_id == user_id:
        return jsonify({"erreur": "Vous ne pouvez pas vous ajouter vous-même"}), 400

    try:
        # Le destinataire existe-t-il ?
        cible = (
            supabase.table("profils")
            .select("id")
            .eq("id", destinataire_id)
            .execute()
        )
        if not cible.data:
            return jsonify({"erreur": "Utilisateur introuvable"}), 404

        # Une relation existe-t-elle déjà (dans un sens ou dans l'autre) ?
        existante = (
            supabase.table("amis")
            .select("id, statut")
            .or_(
                f"and(demandeur_id.eq.{user_id},destinataire_id.eq.{destinataire_id}),"
                f"and(demandeur_id.eq.{destinataire_id},destinataire_id.eq.{user_id})"
            )
            .execute()
        )
        if existante.data:
            return jsonify({"erreur": "Une relation existe déjà avec cet utilisateur"}), 409

        res = (
            supabase.table("amis")
            .insert({
                "demandeur_id":    user_id,
                "destinataire_id": destinataire_id,
                "statut":          "en_attente",
            })
            .execute()
        )

        amitie = res.data[0]

        # ── Notifier le destinataire ──────────────────────────
        prenom_demandeur = _prenom_de(user_id)
        creer_notification(
            profil_id=destinataire_id,
            type_="demande_ami",
            titre="Nouvelle demande d'ami",
            message=f"{prenom_demandeur} souhaite devenir votre ami.",
            amitie_id=amitie["id"],
        )

        return jsonify({"message": "Demande envoyée", "amitie": amitie}), 201

    except Exception:
        current_app.logger.exception("Erreur envoi demande d'ami")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /amis/repondre ──────────────────────────────────────
# Body JSON : { "amitie_id": "<uuid>", "action": "accepter" | "refuser" }
@amis_bp.route("/repondre", methods=["POST"])
@token_requis
def repondre_demande(user_id):
    data = request.get_json(silent=True) or {}
    amitie_id = data.get("amitie_id", "").strip()
    action    = data.get("action", "").strip().lower()

    if not amitie_id or action not in ("accepter", "refuser"):
        return jsonify({"erreur": "amitie_id et action ('accepter' ou 'refuser') requis"}), 400

    nouveau_statut = "accepte" if action == "accepter" else "refuse"

    try:
        relation = (
            supabase.table("amis")
            .select("id, demandeur_id, destinataire_id, statut")
            .eq("id", amitie_id)
            .single()
            .execute()
        )

        if not relation.data:
            return jsonify({"erreur": "Demande introuvable"}), 404

        # Seul le destinataire peut accepter/refuser une demande
        if relation.data["destinataire_id"] != user_id:
            return jsonify({"erreur": "Action non autorisée"}), 403

        if relation.data["statut"] != "en_attente":
            return jsonify({"erreur": "Cette demande a déjà été traitée"}), 409

        res = (
            supabase.table("amis")
            .update({"statut": nouveau_statut})
            .eq("id", amitie_id)
            .execute()
        )

        # ── Notifier le demandeur si la demande a été acceptée ─
        if nouveau_statut == "accepte":
            prenom_destinataire = _prenom_de(user_id)
            creer_notification(
                profil_id=relation.data["demandeur_id"],
                type_="nouvel_ami",
                titre="Demande acceptée",
                message=f"{prenom_destinataire} a accepté votre demande d'ami.",
                amitie_id=amitie_id,
            )

        return jsonify({"message": f"Demande {nouveau_statut}e", "amitie": res.data[0]}), 200

    except Exception:
        current_app.logger.exception("Erreur réponse demande d'ami")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── DELETE /amis/<amitie_id> ─────────────────────────────────
# Retirer un ami (ou annuler/refuser une demande envoyée).
@amis_bp.route("/<amitie_id>", methods=["DELETE"])
@token_requis
def retirer_ami(user_id, amitie_id):
    try:
        relation = (
            supabase.table("amis")
            .select("id, demandeur_id, destinataire_id")
            .eq("id", amitie_id)
            .single()
            .execute()
        )

        if not relation.data:
            return jsonify({"erreur": "Relation introuvable"}), 404

        if user_id not in (relation.data["demandeur_id"], relation.data["destinataire_id"]):
            return jsonify({"erreur": "Action non autorisée"}), 403

        supabase.table("amis").delete().eq("id", amitie_id).execute()

        return jsonify({"message": "Relation supprimée"}), 200

    except Exception:
        current_app.logger.exception("Erreur suppression ami")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /amis/<amitie_id>/inviter-jeu ───────────────────────
# Envoie une notification "demande_match" à l'ami pour l'inviter à jouer.
# Body JSON optionnel : { "jeu": "Roulette" }
@amis_bp.route("/<amitie_id>/inviter-jeu", methods=["POST"])
@token_requis
def inviter_a_jouer(user_id, amitie_id):
    data = request.get_json(silent=True) or {}
    jeu = str(data.get("jeu", "")).strip()[:50]

    try:
        relation = (
            supabase.table("amis")
            .select("id, demandeur_id, destinataire_id, statut")
            .eq("id", amitie_id)
            .single()
            .execute()
        )

        if not relation.data:
            return jsonify({"erreur": "Relation introuvable"}), 404

        if relation.data["statut"] != "accepte":
            return jsonify({"erreur": "Vous n'êtes pas amis avec cet utilisateur"}), 409

        if user_id not in (relation.data["demandeur_id"], relation.data["destinataire_id"]):
            return jsonify({"erreur": "Action non autorisée"}), 403

        ami_id = _autre_id(relation.data, user_id)
        prenom_expediteur = _prenom_de(user_id)

        message = (
            f"{prenom_expediteur} vous invite à jouer à {jeu}."
            if jeu
            else f"{prenom_expediteur} vous invite à jouer."
        )

        creer_notification(
            profil_id=ami_id,
            type_="demande_match",
            titre="Invitation à jouer",
            message=message,
            amitie_id=amitie_id,
        )

        return jsonify({"message": "Invitation envoyée"}), 200

    except Exception:
        current_app.logger.exception("Erreur invitation à jouer")
        return jsonify({"erreur": "Erreur serveur"}), 500
