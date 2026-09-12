from datetime import datetime, timezone
from flask import Blueprint, request, jsonify, current_app
from database import supabase
from middleware import token_requis
from routes.notifications_routes import creer_notification, supprimer_invitation_notification
from gode.moteur import lancer_des, total, resoudre_manche

gode_bp = Blueprint("gode", __name__, url_prefix="/gode")


# ── Helpers ───────────────────────────────────────────────────

def _prenom_de(profil_id: str) -> str:
    try:
        res = (
            supabase.table("profils")
            .select("prenom")
            .eq("id", profil_id)
            .single()
            .execute()
        )
        return res.data["prenom"] if res.data else "Un adversaire"
    except Exception:
        return "Un adversaire"


def _ajuster_points(profil_id: str, delta: int) -> bool:
    """Débite (delta<0) ou crédite (delta>0) les points d'un profil de façon atomique.
    Retourne False si le solde serait devenu négatif (opération annulée)."""
    try:
        supabase.rpc(
            "ajuster_points", {"p_profil_id": profil_id, "p_delta": delta}
        ).execute()
        return True
    except Exception as e:
        if "POINTS_INSUFFISANTS" in str(e):
            return False
        raise


def _mon_camp(partie: dict, user_id: str) -> str:
    return "j1" if partie["joueur1_id"] == user_id else "j2"


def _nom_adversaire(partie: dict, camp_utilisateur: str) -> str:
    if partie["contre_robot"]:
        return "Robot"
    autre_id = partie["joueur2_id"] if camp_utilisateur == "j1" else partie["joueur1_id"]
    return _prenom_de(autre_id) if autre_id else "Adversaire"


def _serialiser_partie(partie: dict, user_id: str) -> dict:
    camp = _mon_camp(partie, user_id)
    autre_camp = "j2" if camp == "j1" else "j1"

    mon_lancer = partie.get(f"{camp}_lancer")
    adversaire_a_lance = partie.get(f"{autre_camp}_lancer") is not None

    return {
        "id": partie["id"],
        "statut": partie["statut"],
        "mon_camp": camp,
        "mise": partie["mise"],
        "gain_potentiel": partie["mise"] * 2,
        "contre_robot": partie["contre_robot"],
        "adversaire": _nom_adversaire(partie, camp),
        "manches": partie.get("manches") or [],
        "mon_lancer": mon_lancer,
        "adversaire_a_lance": adversaire_a_lance,
        "c_est_a_moi_de_lancer": partie["statut"] == "en_cours" and mon_lancer is None,
        "created_at": partie["created_at"],
        "updated_at": partie["updated_at"],
    }


def _partie_ou_404(partie_id, user_id):
    res = (
        supabase.table("parties_gode")
        .select("*")
        .eq("id", partie_id)
        .single()
        .execute()
    )
    if not res.data:
        return None, (jsonify({"erreur": "Partie introuvable"}), 404)

    partie = res.data
    if user_id not in (partie["joueur1_id"], partie["joueur2_id"]):
        return None, (jsonify({"erreur": "Action non autorisée"}), 403)

    return partie, None


def _terminer_partie(partie_id, statut, gagnant_id=None, perdant_id=None, mise=0):
    """Solde les points et notifie les joueurs à la fin d'une partie."""
    supabase.table("parties_gode").update({
        "statut": statut,
        "termine_at": datetime.now(timezone.utc).isoformat(),
    }).eq("id", partie_id).execute()

    if gagnant_id:
        _ajuster_points(gagnant_id, mise * 2)
        creer_notification(
            profil_id=gagnant_id, type_="gain", titre="Victoire au Godé !",
            message=f"Vous avez gagné {mise * 2} points au Godé.",
            partie_gode_id=partie_id,
        )
    if perdant_id:
        creer_notification(
            profil_id=perdant_id, type_="perte", titre="Défaite au Godé",
            message=f"Vous avez perdu {mise} points au Godé.",
            partie_gode_id=partie_id,
        )


# ── POST /gode/robot ──────────────────────────────────────────
# Crée une partie contre le robot. Body : { "mise": 100 }
@gode_bp.route("/robot", methods=["POST"])
@token_requis
def creer_partie_robot(user_id):
    data = request.get_json(silent=True) or {}
    try:
        mise = int(data.get("mise", 0))
    except (TypeError, ValueError):
        return jsonify({"erreur": "Mise invalide"}), 400

    if mise <= 0:
        return jsonify({"erreur": "La mise doit être positive"}), 400

    try:
        if not _ajuster_points(user_id, -mise):
            return jsonify({"erreur": "Points insuffisants"}), 400

        res = (
            supabase.table("parties_gode")
            .insert({
                "joueur1_id": user_id,
                "joueur2_id": None,
                "contre_robot": True,
                "mise": mise,
                "statut": "en_cours",
            })
            .execute()
        )
        partie = res.data[0]
        return jsonify({"partie": _serialiser_partie(partie, user_id)}), 201

    except Exception:
        current_app.logger.exception("Erreur création partie robot (godé)")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /gode/amis/<amitie_id>/inviter ───────────────────────
# Body : { "mise": 100 }
@gode_bp.route("/amis/<amitie_id>/inviter", methods=["POST"])
@token_requis
def inviter_ami(user_id, amitie_id):
    data = request.get_json(silent=True) or {}
    try:
        mise = int(data.get("mise", 0))
    except (TypeError, ValueError):
        return jsonify({"erreur": "Mise invalide"}), 400
    if mise <= 0:
        return jsonify({"erreur": "La mise doit être positive"}), 400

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

        ami_id = (
            relation.data["destinataire_id"]
            if relation.data["demandeur_id"] == user_id
            else relation.data["demandeur_id"]
        )

        if not _ajuster_points(user_id, -mise):
            return jsonify({"erreur": "Points insuffisants"}), 400

        res = (
            supabase.table("parties_gode")
            .insert({
                "joueur1_id": user_id,
                "joueur2_id": ami_id,
                "contre_robot": False,
                "mise": mise,
                "statut": "en_attente_adversaire",
                "amitie_id": amitie_id,
            })
            .execute()
        )
        partie = res.data[0]

        prenom_expediteur = _prenom_de(user_id)
        creer_notification(
            profil_id=ami_id,
            type_="demande_match",
            titre="Invitation au Godé",
            message=f"{prenom_expediteur} vous invite à jouer au Godé pour {mise} points.",
            amitie_id=amitie_id,
            partie_gode_id=partie["id"],
        )

        return jsonify({"partie": _serialiser_partie(partie, user_id)}), 201

    except Exception:
        current_app.logger.exception("Erreur invitation godé")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /gode/parties/<id>/accepter ──────────────────────────
@gode_bp.route("/parties/<partie_id>/accepter", methods=["POST"])
@token_requis
def accepter_invitation(user_id, partie_id):
    try:
        partie, erreur = _partie_ou_404(partie_id, user_id)
        if erreur:
            return erreur
        if partie["statut"] != "en_attente_adversaire":
            return jsonify({"erreur": "Cette invitation n'est plus disponible"}), 409
        if partie["joueur2_id"] != user_id:
            return jsonify({"erreur": "Seul le joueur invité peut accepter"}), 403

        if not _ajuster_points(user_id, -partie["mise"]):
            return jsonify({"erreur": "Points insuffisants"}), 400

        supabase.table("parties_gode").update({"statut": "en_cours"}).eq(
            "id", partie_id
        ).execute()

        creer_notification(
            profil_id=partie["joueur1_id"],
            type_="demande_match",
            titre="Invitation acceptée",
            message=f"{_prenom_de(user_id)} a accepté votre invitation au Godé. Lancez les dés !",
            partie_gode_id=partie_id,
        )

        partie["statut"] = "en_cours"
        return jsonify({"partie": _serialiser_partie(partie, user_id)}), 200

    except Exception:
        current_app.logger.exception("Erreur acceptation invitation godé")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /gode/parties/<id>/refuser ───────────────────────────
@gode_bp.route("/parties/<partie_id>/refuser", methods=["POST"])
@token_requis
def refuser_invitation(user_id, partie_id):
    try:
        partie, erreur = _partie_ou_404(partie_id, user_id)
        if erreur:
            return erreur
        if partie["statut"] != "en_attente_adversaire":
            return jsonify({"erreur": "Cette invitation n'est plus disponible"}), 409
        if partie["joueur2_id"] != user_id:
            return jsonify({"erreur": "Seul le joueur invité peut refuser"}), 403

        _ajuster_points(partie["joueur1_id"], partie["mise"])  # remboursement

        supabase.table("parties_gode").update({"statut": "annulee"}).eq(
            "id", partie_id
        ).execute()

        creer_notification(
            profil_id=partie["joueur1_id"],
            type_="systeme",
            titre="Invitation refusée",
            message=f"{_prenom_de(user_id)} a refusé votre invitation au Godé. Votre mise a été remboursée.",
            partie_gode_id=partie_id,
        )

        return jsonify({"message": "Invitation refusée"}), 200

    except Exception:
        current_app.logger.exception("Erreur refus invitation godé")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /gode/parties/<id>/annuler ───────────────────────────
# L'invitant annule une invitation avant que l'invité n'ait répondu :
# mise remboursée, partie annulée, et la notification d'invitation
# disparaît chez l'invité.
@gode_bp.route("/parties/<partie_id>/annuler", methods=["POST"])
@token_requis
def annuler_invitation(user_id, partie_id):
    try:
        partie, erreur = _partie_ou_404(partie_id, user_id)
        if erreur:
            return erreur
        if partie["statut"] != "en_attente_adversaire":
            return jsonify({"erreur": "Cette invitation ne peut plus être annulée"}), 409
        if partie["joueur1_id"] != user_id:
            return jsonify({"erreur": "Seul l'invitant peut annuler"}), 403

        _ajuster_points(user_id, partie["mise"])  # remboursement

        supabase.table("parties_gode").update({"statut": "annulee"}).eq(
            "id", partie_id
        ).execute()

        supprimer_invitation_notification(
            partie["joueur2_id"], partie_gode_id=partie_id
        )

        return jsonify({"message": "Invitation annulée"}), 200

    except Exception:
        current_app.logger.exception("Erreur annulation invitation godé")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── GET /gode/parties/<id> ────────────────────────────────────
@gode_bp.route("/parties/<partie_id>", methods=["GET"])
@token_requis
def etat_partie_route(user_id, partie_id):
    try:
        partie, erreur = _partie_ou_404(partie_id, user_id)
        if erreur:
            return erreur
        return jsonify({"partie": _serialiser_partie(partie, user_id)}), 200
    except Exception:
        current_app.logger.exception("Erreur lecture partie godé")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /gode/parties/<id>/lancer ────────────────────────────
# Lance les dés pour le joueur connecté (2 dés). Si la partie est
# contre le robot, celui-ci lance automatiquement dans la foulée.
@gode_bp.route("/parties/<partie_id>/lancer", methods=["POST"])
@token_requis
def lancer(user_id, partie_id):
    try:
        partie, erreur = _partie_ou_404(partie_id, user_id)
        if erreur:
            return erreur

        if partie["statut"] != "en_cours":
            return jsonify({"erreur": "Cette partie n'est plus en cours"}), 409

        camp = _mon_camp(partie, user_id)
        if partie.get(f"{camp}_lancer") is not None:
            return jsonify({"erreur": "Vous avez déjà lancé, en attente de l'adversaire"}), 409

        des_moi = lancer_des()
        maj = {f"{camp}_lancer": des_moi}

        autre_camp = "j2" if camp == "j1" else "j1"

        # ── Le robot lance automatiquement s'il n'a pas encore joué ──
        if partie["contre_robot"] and autre_camp == "j2" and partie.get("j2_lancer") is None:
            maj["j2_lancer"] = lancer_des()

        des_j1 = maj.get("j1_lancer", partie.get("j1_lancer"))
        des_j2 = maj.get("j2_lancer", partie.get("j2_lancer"))

        evenement = "en_attente"

        if des_j1 is not None and des_j2 is not None:
            resultat = resoudre_manche(des_j1, des_j2)
            manches = list(partie.get("manches") or [])
            manches.append({
                "j1": des_j1, "j2": des_j2,
                "total_j1": total(des_j1), "total_j2": total(des_j2),
            })
            maj["manches"] = manches

            if resultat == "egalite":
                maj["j1_lancer"] = None
                maj["j2_lancer"] = None
                evenement = "egalite"
                supabase.table("parties_gode").update(maj).eq("id", partie_id).execute()
                partie_maj = {**partie, **maj}
                return jsonify({"partie": _serialiser_partie(partie_maj, user_id), "evenement": evenement}), 200

            # ── Victoire déterminée ──
            statut_final = "termine_j1" if resultat == "j1" else "termine_j2"
            maj["j1_lancer"] = None
            maj["j2_lancer"] = None
            maj["statut"] = statut_final
            maj["termine_at"] = datetime.now(timezone.utc).isoformat()
            supabase.table("parties_gode").update(maj).eq("id", partie_id).execute()

            # En partie robot, joueur2_id est toujours None : la notification
            # de gain/perte n'est donc envoyée qu'au joueur humain concerné.
            gagnant_id = partie["joueur1_id"] if resultat == "j1" else partie["joueur2_id"]
            perdant_id = partie["joueur2_id"] if resultat == "j1" else partie["joueur1_id"]

            _terminer_partie(partie_id, statut_final, gagnant_id=gagnant_id,
                              perdant_id=perdant_id, mise=partie["mise"])

            partie_maj = {**partie, **maj}
            evenement = "victoire" if _mon_camp(partie_maj, user_id) == resultat else "defaite"
            return jsonify({"partie": _serialiser_partie(partie_maj, user_id), "evenement": evenement}), 200

        # ── En attente que l'adversaire (humain) lance à son tour ──
        supabase.table("parties_gode").update(maj).eq("id", partie_id).execute()
        partie_maj = {**partie, **maj}
        return jsonify({"partie": _serialiser_partie(partie_maj, user_id), "evenement": evenement}), 200

    except Exception:
        current_app.logger.exception("Erreur lancer godé")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /gode/parties/<id>/abandonner ────────────────────────
@gode_bp.route("/parties/<partie_id>/abandonner", methods=["POST"])
@token_requis
def abandonner(user_id, partie_id):
    try:
        partie, erreur = _partie_ou_404(partie_id, user_id)
        if erreur:
            return erreur
        if partie["statut"] != "en_cours":
            return jsonify({"erreur": "Cette partie n'est plus en cours"}), 409

        camp = _mon_camp(partie, user_id)
        statut_final = "termine_j2" if camp == "j1" else "termine_j1"

        gagnant_id = None
        if not partie["contre_robot"]:
            gagnant_id = partie["joueur2_id"] if camp == "j1" else partie["joueur1_id"]

        _terminer_partie(partie_id, statut_final, gagnant_id=gagnant_id,
                          perdant_id=user_id, mise=partie["mise"])

        return jsonify({"message": "Vous avez abandonné la partie"}), 200

    except Exception:
        current_app.logger.exception("Erreur abandon godé")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /gode/matchmaking/rejoindre ──────────────────────────
# Body : { "mise": 100 }
@gode_bp.route("/matchmaking/rejoindre", methods=["POST"])
@token_requis
def rejoindre_matchmaking(user_id):
    data = request.get_json(silent=True) or {}
    try:
        mise = int(data.get("mise", 0))
    except (TypeError, ValueError):
        return jsonify({"erreur": "Mise invalide"}), 400
    if mise <= 0:
        return jsonify({"erreur": "La mise doit être positive"}), 400

    try:
        if not _ajuster_points(user_id, -mise):
            return jsonify({"erreur": "Points insuffisants"}), 400

        res = supabase.rpc(
            "gode_matchmaking", {"p_profil_id": user_id, "p_mise": mise}
        ).execute()

        ligne = res.data[0] if isinstance(res.data, list) and res.data else res.data

        if ligne and ligne.get("statut") == "appariee":
            partie_id = ligne["partie_id"]
            partie_res = (
                supabase.table("parties_gode").select("*").eq("id", partie_id).single().execute()
            )
            partie = partie_res.data
            return jsonify({
                "statut": "appariee",
                "partie": _serialiser_partie(partie, user_id),
            }), 200

        return jsonify({"statut": "en_attente"}), 200

    except Exception:
        current_app.logger.exception("Erreur matchmaking godé")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /gode/matchmaking/quitter ────────────────────────────
@gode_bp.route("/matchmaking/quitter", methods=["POST"])
@token_requis
def quitter_matchmaking(user_id):
    try:
        entree = (
            supabase.table("gode_file_attente")
            .select("id, mise")
            .eq("profil_id", user_id)
            .execute()
        )
        if entree.data:
            mise = entree.data[0]["mise"]
            supabase.table("gode_file_attente").delete().eq("profil_id", user_id).execute()
            _ajuster_points(user_id, mise)  # remboursement

        return jsonify({"message": "File d'attente quittée"}), 200

    except Exception:
        current_app.logger.exception("Erreur sortie matchmaking godé")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── GET /gode/matchmaking/statut ──────────────────────────────
@gode_bp.route("/matchmaking/statut", methods=["GET"])
@token_requis
def statut_matchmaking(user_id):
    try:
        entree = (
            supabase.table("gode_file_attente")
            .select("id")
            .eq("profil_id", user_id)
            .execute()
        )
        if entree.data:
            return jsonify({"statut": "en_attente"}), 200

        recent = (
            supabase.table("parties_gode")
            .select("*")
            .or_(f"joueur1_id.eq.{user_id},joueur2_id.eq.{user_id}")
            .eq("statut", "en_cours")
            .eq("contre_robot", False)
            .is_("amitie_id", "null")
            .order("created_at", desc=True)
            .limit(1)
            .execute()
        )
        if recent.data:
            return jsonify({
                "statut": "appariee",
                "partie": _serialiser_partie(recent.data[0], user_id),
            }), 200

        return jsonify({"statut": "introuvable"}), 200

    except Exception:
        current_app.logger.exception("Erreur statut matchmaking godé")
        return jsonify({"erreur": "Erreur serveur"}), 500
