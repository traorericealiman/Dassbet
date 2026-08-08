# ============================================================
# DASSBET — Moteur de jeu : Dames internationales (10x10)
# ============================================================
#
# Implémente les règles officielles FMJD / règles internationales :
#   - Plateau 10x10, 50 cases jouables (numérotées 1 à 50)
#   - Chaque joueur commence avec 20 pions
#   - Les pions se déplacent en diagonale vers l'avant uniquement
#   - Les pions PRENNENT en diagonale, vers l'avant OU l'arrière
#   - Les dames (pions promus) se déplacent et prennent "en vol"
#     (n'importe quelle distance en diagonale)
#   - La prise est OBLIGATOIRE
#   - RÈGLE DE LA PRISE MAXIMALE : si plusieurs séquences de prise
#     sont possibles, seules celles qui capturent le plus grand
#     nombre de pièces sont autorisées
#   - Une pièce capturée reste sur le plateau (obstacle) jusqu'à la
#     fin du coup complet — elle ne peut pas être reprise ni traversée
#   - Un pion qui termine son coup sur la dernière rangée devient dame ;
#     s'il ne fait que passer par cette rangée en cours de prise
#     multiple, il reste pion pour la suite du coup
#   - Nulle si 25 coups complets (50 demi-coups) sans prise
#
# Représentation interne :
#   plateau = liste de 50 éléments (indice 0 = case 1 ... indice 49 = case 50)
#   chaque élément vaut None (case vide) ou une chaîne de 3 caractères :
#     "j1p" = pion joueur1, "j1d" = dame joueur1,
#     "j2p" = pion joueur2, "j2d" = dame joueur2
#
#   joueur1 commence sur les cases 31-50 et avance vers la case 1
#   joueur2 commence sur les cases 1-20  et avance vers la case 50
# ============================================================

import copy

NB_CASES = 50
DIAGONALES = [(-1, -1), (-1, 1), (1, -1), (1, 1)]

AUTRE_JOUEUR = {"j1": "j2", "j2": "j1"}


# ── Conversion case <-> (ligne, colonne) ───────────────────────

def case_vers_rc(case: int):
    """Case (1-50) -> (ligne, colonne) sur la grille 10x10 (0-indexées)."""
    idx = case - 1
    ligne = idx // 5
    pos = idx % 5
    colonne = pos * 2 + 1 if ligne % 2 == 0 else pos * 2
    return ligne, colonne


def rc_vers_case(ligne: int, colonne: int):
    """(ligne, colonne) -> numéro de case (1-50), ou None si case invalide/claire."""
    if not (0 <= ligne < 10 and 0 <= colonne < 10):
        return None
    if (ligne + colonne) % 2 == 0:
        return None  # case claire, non jouable
    pos = colonne // 2
    return ligne * 5 + pos + 1


# ── Plateau initial ──────────────────────────────────────────

def plateau_initial():
    plateau = [None] * NB_CASES
    for c in range(1, 21):
        plateau[c - 1] = "j2p"
    for c in range(31, 51):
        plateau[c - 1] = "j1p"
    return plateau


# ── Génération des coups ────────────────────────────────────

def _sauts_captures_possibles(plateau, case_actuelle, joueur, type_piece, dejacapturees):
    """
    Retourne la liste des sauts de capture possibles depuis case_actuelle :
    [(case_arrivee, case_capturee), ...]
    """
    resultats = []
    ligne, col = case_vers_rc(case_actuelle)
    adversaire = AUTRE_JOUEUR[joueur]

    if type_piece == "p":
        for dr, dc in DIAGONALES:
            case_voisine = rc_vers_case(ligne + dr, col + dc)
            if case_voisine is None:
                continue
            contenu_voisin = plateau[case_voisine - 1]
            if contenu_voisin is None or not contenu_voisin.startswith(adversaire):
                continue
            if case_voisine in dejacapturees:
                continue
            case_atterrissage = rc_vers_case(ligne + 2 * dr, col + 2 * dc)
            if case_atterrissage is None:
                continue
            if plateau[case_atterrissage - 1] is not None:
                continue
            resultats.append((case_atterrissage, case_voisine))
    else:  # dame — capture "en vol"
        for dr, dc in DIAGONALES:
            l, c = ligne, col
            case_ennemie = None
            while True:
                l += dr
                c += dc
                case_scan = rc_vers_case(l, c)
                if case_scan is None:
                    break
                contenu = plateau[case_scan - 1]
                if contenu is None:
                    continue  # case vide, on continue de scanner
                if contenu.startswith(joueur):
                    break  # pièce alliée : direction bloquée
                # pièce adverse rencontrée
                if case_scan in dejacapturees:
                    break  # pièce déjà capturée ce tour : obstacle infranchissable
                case_ennemie = case_scan
                # chercher les cases d'atterrissage possibles juste après
                l2, c2 = l, c
                while True:
                    l2 += dr
                    c2 += dc
                    case_atterrissage = rc_vers_case(l2, c2)
                    if case_atterrissage is None:
                        break
                    if plateau[case_atterrissage - 1] is not None:
                        break
                    resultats.append((case_atterrissage, case_ennemie))
                break  # une seule pièce ennemie possible par direction
    return resultats


def _captures_pour_piece(plateau, case_depart, joueur, type_piece):
    """Toutes les séquences de prise MAXIMALES possibles pour une pièce donnée."""
    plateau_travail = list(plateau)
    plateau_travail[case_depart - 1] = None  # la pièce quitte virtuellement sa case

    resultats = []

    def dfs(case_actuelle, dejacapturees, chemin):
        suites = _sauts_captures_possibles(
            plateau_travail, case_actuelle, joueur, type_piece, dejacapturees
        )
        if not suites:
            if chemin:
                resultats.append((list(chemin), list(dejacapturees)))
            return
        for case_arrivee, case_capturee in suites:
            chemin.append(case_arrivee)
            dejacapturees.append(case_capturee)
            dfs(case_arrivee, dejacapturees, chemin)
            dejacapturees.pop()
            chemin.pop()

    dfs(case_depart, [], [])
    return [([case_depart] + chemin, prises) for chemin, prises in resultats]


def _coups_simples_pour_piece(plateau, case_depart, joueur, type_piece):
    """Coups sans prise (déplacement simple) pour une pièce donnée."""
    resultats = []
    ligne, col = case_vers_rc(case_depart)

    if type_piece == "p":
        directions = [(-1, -1), (-1, 1)] if joueur == "j1" else [(1, -1), (1, 1)]
        for dr, dc in directions:
            case_cible = rc_vers_case(ligne + dr, col + dc)
            if case_cible is not None and plateau[case_cible - 1] is None:
                resultats.append(([case_depart, case_cible], []))
    else:  # dame
        for dr, dc in DIAGONALES:
            l, c = ligne, col
            while True:
                l += dr
                c += dc
                case_cible = rc_vers_case(l, c)
                if case_cible is None or plateau[case_cible - 1] is not None:
                    break
                resultats.append(([case_depart, case_cible], []))

    return resultats


def coups_legaux(plateau, joueur):
    """
    Retourne la liste des coups légaux pour `joueur`, en appliquant :
      - la prise obligatoire
      - la règle de la prise maximale (majorité)
    Chaque coup est un dict : {"chemin": [...], "prises": [...]}
    """
    pieces = [
        (i + 1, plateau[i][2])
        for i in range(NB_CASES)
        if plateau[i] is not None and plateau[i].startswith(joueur)
    ]

    tous_captures = []
    for case, type_piece in pieces:
        tous_captures.extend(_captures_pour_piece(plateau, case, joueur, type_piece))

    if tous_captures:
        max_prises = max(len(prises) for _, prises in tous_captures)
        coups = [
            {"chemin": chemin, "prises": prises}
            for chemin, prises in tous_captures
            if len(prises) == max_prises
        ]
        return coups

    coups = []
    for case, type_piece in pieces:
        for chemin, prises in _coups_simples_pour_piece(plateau, case, joueur, type_piece):
            coups.append({"chemin": chemin, "prises": prises})
    return coups


# ── Application d'un coup ────────────────────────────────────

def _rangee_promotion(case, joueur):
    ligne, _ = case_vers_rc(case)
    if joueur == "j1":
        return ligne == 0
    return ligne == 9


def appliquer_coup(plateau, joueur, coup):
    """Retourne un NOUVEAU plateau après application du coup (ne mute pas l'original)."""
    nouveau = list(plateau)
    depart = coup["chemin"][0]
    arrivee = coup["chemin"][-1]

    type_piece = nouveau[depart - 1][2]

    for case_capturee in coup["prises"]:
        nouveau[case_capturee - 1] = None

    nouveau[depart - 1] = None

    if type_piece == "p" and _rangee_promotion(arrivee, joueur):
        type_final = "d"
    else:
        type_final = type_piece

    nouveau[arrivee - 1] = f"{joueur}{type_final}"
    return nouveau


# ── État de la partie ────────────────────────────────────────

def nb_pieces(plateau, joueur):
    return sum(1 for c in plateau if c is not None and c.startswith(joueur))


def partie_terminee(plateau, joueur_au_trait):
    """
    Retourne 'perdu' si `joueur_au_trait` n'a plus de coup légal
    (plus de pièces, ou totalement bloqué), sinon None.
    """
    if nb_pieces(plateau, joueur_au_trait) == 0:
        return "perdu"
    if not coups_legaux(plateau, joueur_au_trait):
        return "perdu"
    return None


def coup_valide(coup_soumis, coups_disponibles):
    """Vérifie que le coup soumis par le client correspond exactement à un coup légal."""
    chemin_soumis = coup_soumis.get("chemin") if isinstance(coup_soumis, dict) else None
    if not chemin_soumis or not isinstance(chemin_soumis, list):
        return None
    for c in coups_disponibles:
        if c["chemin"] == chemin_soumis:
            return c
    return None


def serialiser_plateau(plateau):
    """Représentation JSON-friendly du plateau : {case: contenu}."""
    return {str(i + 1): plateau[i] for i in range(NB_CASES) if plateau[i] is not None}
