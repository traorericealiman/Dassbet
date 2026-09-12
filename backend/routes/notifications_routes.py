from flask import Blueprint, request, jsonify, current_app
from database import supabase
from middleware import token_requis

notifications_bp = Blueprint("notifications", __name__, url_prefix="/notifications")

TYPES_VALIDES = (
    "demande_ami",
    "nouvel_ami",
    "demande_match",
    "gain",
    "perte",
    "systeme",
)


# ── Helper interne — utilisé par les autres routes (amis, jeux, etc.) ──
def creer_notification(profil_id: str, type_: str, titre: str, message: str,
                        amitie_id: str | None = None,
                        partie_dames_id: str | None = None,
                        partie_gode_id: str | None = None) -> None:
    """
    Insère une notification pour un profil donné.
    Ne lève jamais d'exception : une notif ratée ne doit jamais faire
    échouer l'action principale (ex. accepter une demande d'ami).
    """
    if type_ not in TYPES_VALIDES:
        current_app.logger.error(f"Type de notification invalide : {type_}")
        return

    try:
        payload = {
            "profil_id": profil_id,
            "type": type_,
            "titre": titre,
            "message": message,
        }
        if amitie_id:
            payload["amitie_id"] = amitie_id
        if partie_dames_id:
            payload["partie_dames_id"] = partie_dames_id
        if partie_gode_id:
            payload["partie_gode_id"] = partie_gode_id

        supabase.table("notifications").insert(payload).execute()
    except Exception:
        current_app.logger.exception("Erreur création notification")


# ── Helper interne — supprime l'invitation en attente envoyée à un ──
# profil pour une partie donnée (utilisé quand l'invitant annule avant
# que l'invité n'ait répondu, pour la faire disparaître chez lui).
def supprimer_invitation_notification(profil_id: str, *,
                                       partie_dames_id: str | None = None,
                                       partie_gode_id: str | None = None) -> None:
    try:
        requete = (
            supabase.table("notifications")
            .delete()
            .eq("profil_id", profil_id)
            .eq("type", "demande_match")
        )
        if partie_dames_id:
            requete = requete.eq("partie_dames_id", partie_dames_id)
        if partie_gode_id:
            requete = requete.eq("partie_gode_id", partie_gode_id)
        requete.execute()
    except Exception:
        current_app.logger.exception("Erreur suppression notification d'invitation")


# ── GET /notifications ──────────────────────────────────────────
# Liste des notifications de l'utilisateur connecté (les plus récentes
# d'abord), avec le nombre de non lues.
@notifications_bp.route("", methods=["GET"])
@token_requis
def liste_notifications(user_id):
    try:
        res = (
            supabase.table("notifications")
            .select("id, type, titre, message, amitie_id, partie_dames_id, partie_gode_id, lue, created_at")
            .eq("profil_id", user_id)
            .order("created_at", desc=True)
            .limit(50)
            .execute()
        )
        notifications = res.data or []
        non_lues = sum(1 for n in notifications if not n["lue"])

        return jsonify({
            "notifications": notifications,
            "non_lues": non_lues,
        }), 200

    except Exception:
        current_app.logger.exception("Erreur liste notifications")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── GET /notifications/compteur ─────────────────────────────────
# Juste le nombre de non lues — léger, pour un badge sur la navbar.
@notifications_bp.route("/compteur", methods=["GET"])
@token_requis
def compteur_non_lues(user_id):
    try:
        res = (
            supabase.table("notifications")
            .select("id", count="exact")
            .eq("profil_id", user_id)
            .eq("lue", False)
            .execute()
        )
        return jsonify({"non_lues": res.count or 0}), 200

    except Exception:
        current_app.logger.exception("Erreur compteur notifications")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /notifications/<id>/lue ────────────────────────────────
# Marque une notification comme lue.
@notifications_bp.route("/<notification_id>/lue", methods=["POST"])
@token_requis
def marquer_lue(user_id, notification_id):
    try:
        notif = (
            supabase.table("notifications")
            .select("id, profil_id")
            .eq("id", notification_id)
            .single()
            .execute()
        )
        if not notif.data:
            return jsonify({"erreur": "Notification introuvable"}), 404

        if notif.data["profil_id"] != user_id:
            return jsonify({"erreur": "Action non autorisée"}), 403

        supabase.table("notifications").update({"lue": True}).eq(
            "id", notification_id
        ).execute()

        return jsonify({"message": "Notification marquée comme lue"}), 200

    except Exception:
        current_app.logger.exception("Erreur marquage notification lue")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /notifications/tout-lire ───────────────────────────────
# Marque toutes les notifications de l'utilisateur comme lues.
@notifications_bp.route("/tout-lire", methods=["POST"])
@token_requis
def tout_marquer_lu(user_id):
    try:
        supabase.table("notifications").update({"lue": True}).eq(
            "profil_id", user_id
        ).eq("lue", False).execute()

        return jsonify({"message": "Toutes les notifications sont marquées comme lues"}), 200

    except Exception:
        current_app.logger.exception("Erreur marquage global notifications")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── DELETE /notifications/<id> ──────────────────────────────────
@notifications_bp.route("/<notification_id>", methods=["DELETE"])
@token_requis
def supprimer_notification(user_id, notification_id):
    try:
        notif = (
            supabase.table("notifications")
            .select("id, profil_id")
            .eq("id", notification_id)
            .single()
            .execute()
        )
        if not notif.data:
            return jsonify({"erreur": "Notification introuvable"}), 404

        if notif.data["profil_id"] != user_id:
            return jsonify({"erreur": "Action non autorisée"}), 403

        supabase.table("notifications").delete().eq("id", notification_id).execute()

        return jsonify({"message": "Notification supprimée"}), 200

    except Exception:
        current_app.logger.exception("Erreur suppression notification")
        return jsonify({"erreur": "Erreur serveur"}), 500