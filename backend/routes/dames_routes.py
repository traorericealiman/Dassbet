from datetime import datetime, timezone
from flask import Blueprint, request, jsonify, current_app
from database import supabase
from middleware import token_requis
from routes.notifications_routes import creer_notification, supprimer_invitation_notification
from dames.moteur import (
    plateau_initial,
    coups_legaux,
    appliquer_coup,
    coup_valide,
    partie_terminee,
    serialiser_plateau,
    AUTRE_JOUEUR,
)
from dames.ia import choisir_coup, NIVEAUX

dames_bp = Blueprint("dames", __name__, url_prefix="/dames")

SEUIL_NULLE = 50  # demi-coups sans prise avant nulle (≈ 25 coups complets, règle FMJD simplifiée)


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


def _points_de(profil_id: str):
    res = (
        supabase.table("profils")
        .select("points")
        .eq("id", profil_id)
        .single()
        .execute()
    )
    return res.data["points"] if res.data else None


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


def _dict_vers_liste(plateau_dict):
    liste = [None] * 50
    for k, v in (plateau_dict or {}).items():
        liste[int(k) - 1] = v
    return liste


def _mon_camp(partie: dict, user_id: str) -> str:
    return "j1" if partie["joueur1_id"] == user_id else "j2"


def _nom_adversaire(partie: dict, camp_utilisateur: str) -> str:
    if partie["contre_robot"]:
        return f"Robot ({partie.get('niveau_robot', 'moyen')})"
    autre_id = partie["joueur2_id"] if camp_utilisateur == "j1" else partie["joueur1_id"]
    return _prenom_de(autre_id) if autre_id else "Adversaire"


def _serialiser_partie(partie: dict, user_id: str) -> dict:
    camp = _mon_camp(partie, user_id)
    plateau_liste = _dict_vers_liste(partie["plateau"])

    coups = []
    if partie["statut"] == "en_cours":
        camp_au_trait = partie["tour"]
        coups = coups_legaux(plateau_liste, camp_au_trait)

    return {
        "id": partie["id"],
        "statut": partie["statut"],
        "plateau": partie["plateau"],
        "tour": partie["tour"],
        "mon_camp": camp,
        "c_est_mon_tour": partie["statut"] == "en_cours" and partie["tour"] == camp,
        "mise": partie["mise"],
        "gain_potentiel": partie["mise"] * 2,
        "contre_robot": partie["contre_robot"],
        "niveau_robot": partie.get("niveau_robot"),
        "adversaire": _nom_adversaire(partie, camp),
        "coups_legaux": coups,
        "coups_sans_prise": partie["coups_sans_prise"],
        "created_at": partie["created_at"],
        "updated_at": partie["updated_at"],
    }


def _partie_ou_404(partie_id, user_id):
    res = (
        supabase.table("parties_dames")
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


def _terminer_partie(partie_id, statut, gagnant_id=None, perdant_id=None, mise=0,
                      j1_id=None, j2_id=None, nulle=False):
    """Solde les points et notifie les joueurs à la fin d'une partie."""
    supabase.table("parties_dames").update({
        "statut": statut,
        "termine_at": datetime.now(timezone.utc).isoformat(),
    }).eq("id", partie_id).execute()

    if nulle:
        # Remboursement des deux mises
        if j1_id:
            _ajuster_points(j1_id, mise)
            creer_notification(
                profil_id=j1_id, type_="systeme", titre="Partie nulle",
                message="Votre partie de dames s'est terminée par une nulle. Votre mise vous a été remboursée.",
                partie_dames_id=partie_id,
            )
        if j2_id:
            _ajuster_points(j2_id, mise)
            creer_notification(
                profil_id=j2_id, type_="systeme", titre="Partie nulle",
                message="Votre partie de dames s'est terminée par une nulle. Votre mise vous a été remboursée.",
                partie_dames_id=partie_id,
            )
        return

    if gagnant_id:
        _ajuster_points(gagnant_id, mise * 2)
        creer_notification(
            profil_id=gagnant_id, type_="gain", titre="Victoire aux dames !",
            message=f"Vous avez gagné {mise * 2} points à la partie de dames.",
            partie_dames_id=partie_id,
        )
    if perdant_id:
        creer_notification(
            profil_id=perdant_id, type_="perte", titre="Défaite aux dames",
            message=f"Vous avez perdu {mise} points à la partie de dames.",
            partie_dames_id=partie_id,
        )


# ── POST /dames/robot ────────────────────────────────────────
# Crée une partie contre le robot. Body : { "mise": 100, "niveau": "moyen" }
@dames_bp.route("/robot", methods=["POST"])
@token_requis
def creer_partie_robot(user_id):
    data = request.get_json(silent=True) or {}
    try:
        mise = int(data.get("mise", 0))
    except (TypeError, ValueError):
        return jsonify({"erreur": "Mise invalide"}), 400
    niveau = str(data.get("niveau", "")).strip().lower()

    if mise <= 0:
        return jsonify({"erreur": "La mise doit être positive"}), 400
    if niveau not in NIVEAUX:
        return jsonify({"erreur": f"Niveau invalide ({', '.join(NIVEAUX)})"}), 400

    try:
        if not _ajuster_points(user_id, -mise):
            return jsonify({"erreur": "Points insuffisants"}), 400

        res = (
            supabase.table("parties_dames")
            .insert({
                "joueur1_id": user_id,
                "joueur2_id": None,
                "contre_robot": True,
                "niveau_robot": niveau,
                "mise": mise,
                "statut": "en_cours",
                "plateau": serialiser_plateau(plateau_initial()),
                "tour": "j1",
            })
            .execute()
        )
        partie = res.data[0]
        return jsonify({"partie": _serialiser_partie(partie, user_id)}), 201

    except Exception:
        current_app.logger.exception("Erreur création partie robot")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /dames/amis/<amitie_id>/inviter ─────────────────────
# Body : { "mise": 100 }
@dames_bp.route("/amis/<amitie_id>/inviter", methods=["POST"])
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
            supabase.table("parties_dames")
            .insert({
                "joueur1_id": user_id,
                "joueur2_id": ami_id,
                "contre_robot": False,
                "mise": mise,
                "statut": "en_attente_adversaire",
                "plateau": serialiser_plateau(plateau_initial()),
                "tour": "j1",
                "amitie_id": amitie_id,
            })
            .execute()
        )
        partie = res.data[0]

        prenom_expediteur = _prenom_de(user_id)
        creer_notification(
            profil_id=ami_id,
            type_="demande_match",
            titre="Invitation aux dames",
            message=f"{prenom_expediteur} vous invite à jouer aux dames pour {mise} points.",
            amitie_id=amitie_id,
            partie_dames_id=partie["id"],
        )

        return jsonify({"partie": _serialiser_partie(partie, user_id)}), 201

    except Exception:
        current_app.logger.exception("Erreur invitation dames")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /dames/parties/<id>/accepter ────────────────────────
@dames_bp.route("/parties/<partie_id>/accepter", methods=["POST"])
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

        supabase.table("parties_dames").update({"statut": "en_cours"}).eq(
            "id", partie_id
        ).execute()

        creer_notification(
            profil_id=partie["joueur1_id"],
            type_="demande_match",
            titre="Invitation acceptée",
            message=f"{_prenom_de(user_id)} a accepté votre invitation aux dames. À vous de jouer !",
            partie_dames_id=partie_id,
        )

        partie["statut"] = "en_cours"
        return jsonify({"partie": _serialiser_partie(partie, user_id)}), 200

    except Exception:
        current_app.logger.exception("Erreur acceptation invitation dames")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /dames/parties/<id>/refuser ─────────────────────────
@dames_bp.route("/parties/<partie_id>/refuser", methods=["POST"])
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

        supabase.table("parties_dames").update({"statut": "annulee"}).eq(
            "id", partie_id
        ).execute()

        creer_notification(
            profil_id=partie["joueur1_id"],
            type_="systeme",
            titre="Invitation refusée",
            message=f"{_prenom_de(user_id)} a refusé votre invitation aux dames. Votre mise a été remboursée.",
            partie_dames_id=partie_id,
        )

        return jsonify({"message": "Invitation refusée"}), 200

    except Exception:
        current_app.logger.exception("Erreur refus invitation dames")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /dames/parties/<id>/annuler ─────────────────────────
# L'invitant annule une invitation avant que l'invité n'ait répondu :
# mise remboursée, partie annulée, et la notification d'invitation
# disparaît chez l'invité.
@dames_bp.route("/parties/<partie_id>/annuler", methods=["POST"])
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

        supabase.table("parties_dames").update({"statut": "annulee"}).eq(
            "id", partie_id
        ).execute()

        supprimer_invitation_notification(
            partie["joueur2_id"], partie_dames_id=partie_id
        )

        return jsonify({"message": "Invitation annulée"}), 200

    except Exception:
        current_app.logger.exception("Erreur annulation invitation dames")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── GET /dames/parties/<id> ───────────────────────────────────
@dames_bp.route("/parties/<partie_id>", methods=["GET"])
@token_requis
def etat_partie_route(user_id, partie_id):
    try:
        partie, erreur = _partie_ou_404(partie_id, user_id)
        if erreur:
            return erreur
        return jsonify({"partie": _serialiser_partie(partie, user_id)}), 200
    except Exception:
        current_app.logger.exception("Erreur lecture partie dames")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /dames/parties/<id>/coup ────────────────────────────
# Body : { "chemin": [33, 22, 11] }
@dames_bp.route("/parties/<partie_id>/coup", methods=["POST"])
@token_requis
def jouer_coup(user_id, partie_id):
    data = request.get_json(silent=True) or {}

    try:
        partie, erreur = _partie_ou_404(partie_id, user_id)
        if erreur:
            return erreur

        if partie["statut"] != "en_cours":
            return jsonify({"erreur": "Cette partie n'est plus en cours"}), 409

        camp = _mon_camp(partie, user_id)
        if partie["tour"] != camp:
            return jsonify({"erreur": "Ce n'est pas votre tour"}), 409

        plateau = _dict_vers_liste(partie["plateau"])
        coups_dispo = coups_legaux(plateau, camp)
        coup = coup_valide(data, coups_dispo)
        if coup is None:
            return jsonify({"erreur": "Coup illégal"}), 400

        plateau = appliquer_coup(plateau, camp, coup)
        coups_sans_prise = 0 if coup["prises"] else partie["coups_sans_prise"] + 1

        evenement = None

        # ── Nulle (règle des 25 coups sans prise) ─────────────
        if coups_sans_prise >= SEUIL_NULLE:
            supabase.table("parties_dames").update({
                "plateau": serialiser_plateau(plateau),
                "coups_sans_prise": coups_sans_prise,
            }).eq("id", partie_id).execute()
            _terminer_partie(
                partie_id, "nulle", mise=partie["mise"], nulle=True,
                j1_id=partie["joueur1_id"],
                j2_id=partie["joueur2_id"] if not partie["contre_robot"] else user_id,
            )
            partie_maj = {**partie, "plateau": serialiser_plateau(plateau), "statut": "nulle"}
            return jsonify({"partie": _serialiser_partie(partie_maj, user_id), "evenement": "nulle"}), 200

        autre_camp = AUTRE_JOUEUR[camp]

        # ── Victoire immédiate (adversaire sans coup légal) ───
        if partie_terminee(plateau, autre_camp) == "perdu":
            statut_final = "termine_j1" if camp == "j1" else "termine_j2"
            gagnant_id = user_id
            perdant_id = (
                (partie["joueur2_id"] if camp == "j1" else partie["joueur1_id"])
                if not partie["contre_robot"] else None
            )
            supabase.table("parties_dames").update({
                "plateau": serialiser_plateau(plateau),
                "coups_sans_prise": coups_sans_prise,
                "tour": autre_camp,
            }).eq("id", partie_id).execute()
            _terminer_partie(partie_id, statut_final, gagnant_id=gagnant_id,
                              perdant_id=perdant_id, mise=partie["mise"])
            partie_maj = {**partie, "plateau": serialiser_plateau(plateau), "statut": statut_final}
            return jsonify({"partie": _serialiser_partie(partie_maj, user_id), "evenement": "victoire"}), 200

        # ── Tour du robot, le cas échéant ──────────────────────
        if partie["contre_robot"]:
            coup_robot = choisir_coup(plateau, "j2", partie.get("niveau_robot", "moyen"))
            if coup_robot is not None:
                plateau = appliquer_coup(plateau, "j2", coup_robot)
                coups_sans_prise = 0 if coup_robot["prises"] else coups_sans_prise + 1

                if coups_sans_prise >= SEUIL_NULLE:
                    _terminer_partie(partie_id, "nulle", mise=partie["mise"], nulle=True,
                                      j1_id=partie["joueur1_id"], j2_id=user_id)
                    supabase.table("parties_dames").update({
                        "plateau": serialiser_plateau(plateau),
                        "coups_sans_prise": coups_sans_prise,
                    }).eq("id", partie_id).execute()
                    partie_maj = {**partie, "plateau": serialiser_plateau(plateau), "statut": "nulle"}
                    return jsonify({"partie": _serialiser_partie(partie_maj, user_id), "evenement": "nulle"}), 200

                if partie_terminee(plateau, "j1") == "perdu":
                    supabase.table("parties_dames").update({
                        "plateau": serialiser_plateau(plateau),
                        "coups_sans_prise": coups_sans_prise,
                        "tour": "j1",
                    }).eq("id", partie_id).execute()
                    _terminer_partie(partie_id, "termine_j2", gagnant_id=None,
                                      perdant_id=user_id, mise=partie["mise"])
                    partie_maj = {**partie, "plateau": serialiser_plateau(plateau), "statut": "termine_j2"}
                    return jsonify({"partie": _serialiser_partie(partie_maj, user_id), "evenement": "defaite"}), 200

            nouveau_tour = "j1"
        else:
            nouveau_tour = autre_camp

        supabase.table("parties_dames").update({
            "plateau": serialiser_plateau(plateau),
            "coups_sans_prise": coups_sans_prise,
            "tour": nouveau_tour,
        }).eq("id", partie_id).execute()

        partie_maj = {
            **partie,
            "plateau": serialiser_plateau(plateau),
            "tour": nouveau_tour,
            "coups_sans_prise": coups_sans_prise,
        }
        return jsonify({"partie": _serialiser_partie(partie_maj, user_id), "evenement": evenement}), 200

    except Exception:
        current_app.logger.exception("Erreur jouer coup dames")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /dames/parties/<id>/abandonner ──────────────────────
@dames_bp.route("/parties/<partie_id>/abandonner", methods=["POST"])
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
        current_app.logger.exception("Erreur abandon dames")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /dames/matchmaking/rejoindre ────────────────────────
# Body : { "mise": 100 }
@dames_bp.route("/matchmaking/rejoindre", methods=["POST"])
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
            "dames_matchmaking", {"p_profil_id": user_id, "p_mise": mise}
        ).execute()

        ligne = res.data[0] if isinstance(res.data, list) and res.data else res.data

        if ligne and ligne.get("statut") == "appariee":
            partie_id = ligne["partie_id"]
            partie_res = (
                supabase.table("parties_dames").select("*").eq("id", partie_id).single().execute()
            )
            partie = partie_res.data
            return jsonify({
                "statut": "appariee",
                "partie": _serialiser_partie(partie, user_id),
            }), 200

        return jsonify({"statut": "en_attente"}), 200

    except Exception:
        current_app.logger.exception("Erreur matchmaking dames")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── POST /dames/matchmaking/quitter ──────────────────────────
@dames_bp.route("/matchmaking/quitter", methods=["POST"])
@token_requis
def quitter_matchmaking(user_id):
    try:
        entree = (
            supabase.table("dames_file_attente")
            .select("id, mise")
            .eq("profil_id", user_id)
            .execute()
        )
        if entree.data:
            mise = entree.data[0]["mise"]
            supabase.table("dames_file_attente").delete().eq("profil_id", user_id).execute()
            _ajuster_points(user_id, mise)  # remboursement

        return jsonify({"message": "File d'attente quittée"}), 200

    except Exception:
        current_app.logger.exception("Erreur sortie matchmaking dames")
        return jsonify({"erreur": "Erreur serveur"}), 500


# ── GET /dames/matchmaking/statut ────────────────────────────
@dames_bp.route("/matchmaking/statut", methods=["GET"])
@token_requis
def statut_matchmaking(user_id):
    try:
        entree = (
            supabase.table("dames_file_attente")
            .select("id")
            .eq("profil_id", user_id)
            .execute()
        )
        if entree.data:
            return jsonify({"statut": "en_attente"}), 200

        recent = (
            supabase.table("parties_dames")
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
        current_app.logger.exception("Erreur statut matchmaking dames")
        return jsonify({"erreur": "Erreur serveur"}), 500
