# ============================================================
# DASSBET — IA du robot pour le jeu de dames
# ============================================================
# Trois niveaux :
#   - facile     : coup légal choisi au hasard
#   - moyen      : minimax + élagage alpha-bêta, profondeur limitée
#   - difficile  : minimax + élagage alpha-bêta, profondeur plus grande
#                  et budget de temps plus large
# ============================================================

import random
import time
from .moteur import coups_legaux, appliquer_coup, AUTRE_JOUEUR, case_vers_rc

NIVEAUX = ("facile", "moyen", "difficile")

_PARAMS = {
    "facile":    {"profondeur": 1, "temps": 0.3},
    "moyen":     {"profondeur": 4, "temps": 1.5},
    "difficile": {"profondeur": 7, "temps": 4.0},
}


def _evaluer(plateau, joueur):
    """Évaluation heuristique du plateau du point de vue de `joueur`."""
    adversaire = AUTRE_JOUEUR[joueur]
    score = 0
    for i, contenu in enumerate(plateau):
        if contenu is None:
            continue
        case = i + 1
        proprietaire = contenu[:2]
        type_piece = contenu[2]
        valeur = 300 if type_piece == "d" else 100

        if type_piece == "p":
            ligne, _ = case_vers_rc(case)
            # bonus d'avancement vers la promotion
            avancement = (9 - ligne) if proprietaire == "j1" else ligne
            valeur += avancement * 2

        score += valeur if proprietaire == joueur else -valeur

    return score


def _negamax(plateau, joueur, profondeur, alpha, beta, limite_temps):
    if time.time() >= limite_temps or profondeur == 0:
        return _evaluer(plateau, joueur), None

    coups = coups_legaux(plateau, joueur)
    if not coups:
        return -100000, None  # aucun coup possible = position perdante

    # Ordonnancement simple : les coups qui capturent le plus sont testés en premier
    coups.sort(key=lambda c: len(c["prises"]), reverse=True)

    meilleur_coup = coups[0]
    meilleur_score = -float("inf")

    for coup in coups:
        nouveau_plateau = appliquer_coup(plateau, joueur, coup)
        score, _ = _negamax(
            nouveau_plateau, AUTRE_JOUEUR[joueur], profondeur - 1, -beta, -alpha, limite_temps
        )
        score = -score

        if score > meilleur_score:
            meilleur_score = score
            meilleur_coup = coup

        alpha = max(alpha, score)
        if alpha >= beta:
            break

        if time.time() >= limite_temps:
            break

    return meilleur_score, meilleur_coup


def choisir_coup(plateau, joueur, niveau):
    """Choisit un coup pour le robot selon le niveau de difficulté."""
    if niveau not in NIVEAUX:
        niveau = "moyen"

    coups = coups_legaux(plateau, joueur)
    if not coups:
        return None

    if niveau == "facile":
        # Un peu de hasard, mais pas totalement aveugle : on évite si possible
        # de perdre bêtement une pièce quand un coup neutre existe.
        if random.random() < 0.75:
            return random.choice(coups)
        params = _PARAMS["facile"]
        limite = time.time() + params["temps"]
        _, coup = _negamax(plateau, joueur, params["profondeur"], -float("inf"), float("inf"), limite)
        return coup or random.choice(coups)

    params = _PARAMS[niveau]
    limite = time.time() + params["temps"]
    _, coup = _negamax(plateau, joueur, params["profondeur"], -float("inf"), float("inf"), limite)
    return coup or random.choice(coups)
