# ============================================================
# DASSBET — Moteur de jeu : Le Godé (dés)
# ============================================================
#
# Règle : chaque joueur lance 2 dés (1 à 6). Le plus grand total
# gagne la mise de l'adversaire. En cas d'égalité, les deux
# joueurs relancent (nouvelle manche) jusqu'à départager.
# ============================================================

import random

NB_DES = 2
FACES = 6


def lancer_des():
    """Retourne un lancer de NB_DES dés, ex: [3, 5]."""
    return [random.randint(1, FACES) for _ in range(NB_DES)]


def total(des):
    return sum(des)


def resoudre_manche(des_j1, des_j2):
    """
    Compare les deux lancers.
    Retourne 'j1', 'j2', ou 'egalite'.
    """
    t1, t2 = total(des_j1), total(des_j2)
    if t1 > t2:
        return "j1"
    if t2 > t1:
        return "j2"
    return "egalite"
