import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_storage.dart';
import '../../services/api_service.dart';
import '../../services/sound_service.dart';
import '../../models/partie_dames.dart';
import '../../widgets/fond.dart';
import '../../widgets/dassbet_widgets.dart';
import '../../widgets/dames/plateau_dames.dart';
import '../../widgets/dames/recap_partie.dart';
import '../../widgets/resultat_overlay.dart';
import 'dames_choix_adversaire_screen.dart';

class DamesJeuScreen extends StatefulWidget {
  final String partieId;
  final PartieDames? partieInitiale;

  const DamesJeuScreen({
    super.key,
    required this.partieId,
    this.partieInitiale,
  });

  @override
  State<DamesJeuScreen> createState() => _DamesJeuScreenState();
}

class _DamesJeuScreenState extends State<DamesJeuScreen> {
  PartieDames? _partie;
  bool _chargement = true;
  String? _erreur;

  int? _caseSelectionnee;
  Set<int> _destinations = {};
  Set<int> _casesEnPrise = {};

  // Rejoue visuellement le coup du robot / de l'adversaire dès qu'on le
  // connaît (case de départ + destination), exactement comme la
  // sélection du joueur — plus besoin d'un texte "à vous / il réfléchit".
  int? _caseAdversaire;
  Set<int> _destinationAdversaire = {};
  Set<int> _casesEnPriseAdversaire = {};
  bool _animationAdversaireEnCours = false;

  bool _coupEnCours = false;
  Map<int, String>? _plateauOptimiste;
  bool _actionEnCours = false;

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.partieInitiale != null) {
      _partie = widget.partieInitiale;
      _chargement = false;
    } else {
      _charger();
    }
    _timer = Timer.periodic(const Duration(seconds: 2, milliseconds: 500), (_) => _rafraichir());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    final result = await ApiService.damesEtatPartie(widget.partieId);
    if (!mounted) return;

    if (result.ok && result.data != null) {
      setState(() {
        _partie =
            PartieDames.fromJson(result.data!['partie'] as Map<String, dynamic>);
        _chargement = false;
      });
    } else {
      setState(() {
        _erreur = result.erreur ?? 'Impossible de charger la partie.';
        _chargement = false;
      });
    }
  }

  Future<void> _rafraichir() async {
    if (!mounted || _coupEnCours || _actionEnCours) return;
    if (_animationAdversaireEnCours) return;
    if (_partie == null || _partie!.estTerminee) return;

    final result = await ApiService.damesEtatPartie(widget.partieId);
    if (!mounted || result.data == null) return;

    final nouvellePartie =
        PartieDames.fromJson(result.data!['partie'] as Map<String, dynamic>);
    final ancienne = _partie!;

    if (nouvellePartie.tour != ancienne.tour ||
        nouvellePartie.statut != ancienne.statut) {
      // Ce n'était pas mon tour et le plateau a changé entre-temps :
      // c'est que l'adversaire humain vient de jouer. On retrouve son
      // coup par différence et on le "rejoue" visuellement avant
      // d'afficher l'état final, comme pour le robot.
      final campAdverse = ancienne.monCamp == 'j1' ? 'j2' : 'j1';
      final coupAdversaire = !ancienne.cEstMonTour && !ancienne.contreRobot
          ? detecterCoup(ancienne.plateau, nouvellePartie.plateau, campAdverse)
          : null;

      if (coupAdversaire != null) {
        await _rejouerCoupAdversaire(coupAdversaire, delaiMs: 700);
        if (!mounted) return;
      }

      setState(() {
        _partie = nouvellePartie;
        _caseSelectionnee = null;
        _destinations = {};
        _casesEnPrise = {};
        _caseAdversaire = null;
        _destinationAdversaire = {};
        _casesEnPriseAdversaire = {};
      });

      if (nouvellePartie.estTerminee) {
        _rafraichirSolde();
      } else if (coupAdversaire != null) {
        if (coupAdversaire.prises.isNotEmpty) {
          SoundService.priseSubie();
        } else {
          SoundService.tour();
        }
      }
    }
  }

  /// Affiche brièvement la case de départ puis la destination d'un coup
  /// déjà connu (robot ou adversaire), pour donner l'impression qu'on le
  /// voit "réfléchir puis jouer" — sans aucun texte ni bouton.
  Future<void> _rejouerCoupAdversaire(
    CoupDetecte coup, {
    required int delaiMs,
  }) async {
    setState(() {
      _animationAdversaireEnCours = true;
      _caseAdversaire = coup.depart;
      _destinationAdversaire = {};
      _casesEnPriseAdversaire = {};
    });

    final phaseSelection = (delaiMs * 0.4).round();
    await Future.delayed(Duration(milliseconds: phaseSelection));
    if (!mounted) return;

    setState(() {
      _destinationAdversaire = {coup.arrivee};
      _casesEnPriseAdversaire = coup.prises;
    });

    await Future.delayed(Duration(milliseconds: delaiMs - phaseSelection));
    if (!mounted) return;

    _animationAdversaireEnCours = false;
  }

  Future<void> _rafraichirSolde() async {
    final result = await ApiService.profil();
    if (result.ok && result.data != null) {
      final token = await AuthStorage.lireToken();
      final userId = await AuthStorage.lireUserId();
      if (token != null && userId != null) {
        await AuthStorage.sauvegarderSession(
          token: token,
          userId: userId,
          prenom: result.data!['prenom'] as String? ?? '',
          points: (result.data!['points'] as num?)?.toInt() ?? 0,
        );
      }
    }
  }

  // ── Interaction avec le plateau ────────────────────────────

  void _onTapCase(int caseNum) {
    final partie = _partie;
    if (partie == null || !partie.cEstMonTour || _coupEnCours) return;
    if (_animationAdversaireEnCours) return;

    final coupsParDepart = partie.coupsParDepart;

    if (_caseSelectionnee == null) {
      if (coupsParDepart.containsKey(caseNum)) {
        _selectionner(caseNum, coupsParDepart[caseNum]!);
      }
      return;
    }

    if (caseNum == _caseSelectionnee) {
      setState(() {
        _caseSelectionnee = null;
        _destinations = {};
        _casesEnPrise = {};
      });
      return;
    }

    final coupsPourDepart = coupsParDepart[_caseSelectionnee] ?? [];
    final coupChoisi = coupsPourDepart.firstWhere(
      (c) => c.arrivee == caseNum,
      orElse: () => const CoupDames(chemin: [], prises: []),
    );

    if (coupChoisi.chemin.isNotEmpty) {
      _jouerCoup(coupChoisi);
      return;
    }

    if (coupsParDepart.containsKey(caseNum)) {
      _selectionner(caseNum, coupsParDepart[caseNum]!);
    }
  }

  void _selectionner(int caseNum, List<CoupDames> coups) {
    SoundService.selection();
    final destinations = coups.map((c) => c.arrivee).toSet();
    final enPrise = coups.expand((c) => c.prises).toSet();
    setState(() {
      _caseSelectionnee = caseNum;
      _destinations = destinations;
      _casesEnPrise = enPrise;
    });
  }

  Future<void> _jouerCoup(CoupDames coup) async {
    final partieActuelle = _partie!;
    final camp = partieActuelle.monCamp;
    final contreRobot = partieActuelle.contreRobot;

    // Affichage optimiste immédiat de MON coup, pendant que le serveur
    // (et, le cas échéant, le robot) traite la suite.
    final plateauApresMonCoup = appliquerCoupLocal(
      partieActuelle.plateau,
      camp,
      coup.chemin,
      coup.prises,
    );

    setState(() {
      _coupEnCours = true;
      _caseSelectionnee = null;
      _destinations = {};
      _casesEnPrise = {};
      _plateauOptimiste = plateauApresMonCoup;
    });

    // Mon propre coup : son de prise (simple ou en chaîne) ou déplacement.
    if (coup.estUnePrise) {
      coup.prises.length > 1 ? SoundService.priseMultiple() : SoundService.prise();
    } else {
      SoundService.coup();
    }

    final debut = DateTime.now();

    final result = await ApiService.damesJouerCoup(
      partieId: widget.partieId,
      chemin: coup.chemin,
    );

    if (!mounted) return;

    if (result.ok && result.data != null) {
      final nouvellePartie =
          PartieDames.fromJson(result.data!['partie'] as Map<String, dynamic>);

      if (contreRobot) {
        // Délai minimum perceptible pour que le robot "réfléchisse" —
        // plus long selon le niveau, même si le serveur a déjà répondu.
        const delais = {'facile': 700, 'moyen': 1100, 'difficile': 1700};
        final cible = delais[partieActuelle.niveauRobot] ?? 1100;
        final ecoule = DateTime.now().difference(debut).inMilliseconds;
        final attenteRestante = cible - ecoule;

        final campRobot = camp == 'j1' ? 'j2' : 'j1';
        final coupRobot = detecterCoup(
          plateauApresMonCoup,
          nouvellePartie.plateau,
          campRobot,
        );

        if (coupRobot != null) {
          await _rejouerCoupAdversaire(
            coupRobot,
            delaiMs: attenteRestante > 300 ? attenteRestante : 300,
          );
          if (!mounted) return;
          if (!nouvellePartie.estTerminee) {
            if (coupRobot.prises.isNotEmpty) {
              SoundService.priseSubie();
            } else {
              SoundService.tour();
            }
          }
        } else if (attenteRestante > 0) {
          await Future.delayed(Duration(milliseconds: attenteRestante));
        }
        if (!mounted) return;
      }

      setState(() {
        _partie = nouvellePartie;
        _plateauOptimiste = null;
        _coupEnCours = false;
        _caseAdversaire = null;
        _destinationAdversaire = {};
        _casesEnPriseAdversaire = {};
      });
      if (nouvellePartie.estTerminee) {
        if (nouvellePartie.estNulle) {
          SoundService.nulle();
        } else if (nouvellePartie.jaiGagne) {
          SoundService.victoire();
        } else {
          SoundService.defaite();
        }
        _rafraichirSolde();
      }
    } else {
      setState(() {
        _coupEnCours = false;
        _plateauOptimiste = null;
        _caseAdversaire = null;
        _destinationAdversaire = {};
        _casesEnPriseAdversaire = {};
      });
      SoundService.erreur();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.erreur ?? 'Coup impossible, actualisation…'),
          backgroundColor: const Color(0xFFE84C4C),
        ),
      );
      _charger();
    }
  }

  // ── Invitation (ami) ────────────────────────────────────────

  Future<void> _accepter() async {
    setState(() => _actionEnCours = true);
    final result = await ApiService.damesAccepterInvitation(widget.partieId);
    if (!mounted) return;
    setState(() => _actionEnCours = false);

    if (result.ok && result.data != null) {
      setState(() {
        _partie =
            PartieDames.fromJson(result.data!['partie'] as Map<String, dynamic>);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.erreur ?? 'Impossible d\u2019accepter l\u2019invitation.'),
          backgroundColor: const Color(0xFFE84C4C),
        ),
      );
    }
  }

  Future<void> _refuser() async {
    setState(() => _actionEnCours = true);
    final result = await ApiService.damesRefuserInvitation(widget.partieId);
    if (!mounted) return;
    setState(() => _actionEnCours = false);

    if (result.ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.erreur ?? 'Impossible de refuser l\u2019invitation.'),
          backgroundColor: const Color(0xFFE84C4C),
        ),
      );
    }
  }

  Future<void> _abandonner() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Abandonner la partie ?'),
        content: Text(
          'Vous perdrez votre mise de ${_partie?.mise ?? 0} points. Cette action est irréversible.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Abandonner')),
        ],
      ),
    );
    if (confirme != true || !mounted) return;

    setState(() => _actionEnCours = true);
    final result = await ApiService.damesAbandonner(widget.partieId);
    if (!mounted) return;
    setState(() => _actionEnCours = false);

    if (result.ok) {
      _charger();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.erreur ?? 'Impossible d\u2019abandonner.'),
          backgroundColor: const Color(0xFFE84C4C),
        ),
      );
    }
  }

  /// Relance directement une nouvelle partie contre le robot avec les
  /// m\u00eames r\u00e9glages (m\u00eame mise, m\u00eame niveau) : pas de retour au menu.
  /// Pour une partie jou\u00e9e contre un ami ou via le matchmaking, on ne
  /// conna\u00eet pas assez le contexte pour la relancer \u00e0 l'identique, donc
  /// on renvoie vers le choix d'adversaire.
  Future<void> _rejouer(PartieDames partie) async {
    if (_actionEnCours) return;

    if (!partie.contreRobot) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const DamesChoixAdversaireScreen(),
        ),
        (r) => r.isFirst,
      );
      return;
    }

    setState(() => _actionEnCours = true);
    final result = await ApiService.damesCreerPartieRobot(
      mise: partie.mise,
      niveau: partie.niveauRobot ?? 'moyen',
    );
    if (!mounted) return;
    setState(() => _actionEnCours = false);

    if (result.ok && result.data != null) {
      final nouvellePartie =
          PartieDames.fromJson(result.data!['partie'] as Map<String, dynamic>);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => DamesJeuScreen(
            partieId: nouvellePartie.id,
            partieInitiale: nouvellePartie,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.erreur ?? 'Impossible de relancer une partie.'),
          backgroundColor: const Color(0xFFE84C4C),
        ),
      );
    }
  }

  bool get _afficheResultatPleinEcran =>
      _partie != null && _partie!.estTerminee && !_chargement;

  @override
  Widget build(BuildContext context) {
    // L'écran de résultat s'affiche en plein écran, sans la marge/le fond
    // orange habituel — identique au rendu du Godé.
    if (_afficheResultatPleinEcran) {
      return Scaffold(body: _buildBody());
    }

    return Fond(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }

    if (_erreur != null || _partie == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DassbetErrorHint(text: _erreur ?? 'Partie introuvable.'),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _charger,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('Réessayer',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    )),
              ),
            ),
          ],
        ),
      );
    }

    final partie = _partie!;

    if (partie.enAttenteAdversaire) {
      return partie.monCamp == 'j2'
          ? _buildInvitationRecue(partie)
          : _buildAttenteEnvoyee(partie);
    }

    if (partie.estTerminee) {
      return _buildResultat(partie);
    }

    return _buildJeu(partie);
  }

  Widget _buildTopBar({VoidCallback? onAbandon}) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.22),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 16),
          ),
        ),
        const Spacer(),
        if (onAbandon != null)
          GestureDetector(
            onTap: onAbandon,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFE84C4C).withOpacity(0.85),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('Abandonner',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  )),
            ),
          ),
      ],
    );
  }

  Widget _buildInvitationRecue(PartieDames partie) {
    return Column(
      children: [
        _buildTopBar(),
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.20),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.sports_esports_rounded,
                      color: Colors.white, size: 40),
                ),
                const SizedBox(height: 20),
                Text('${partie.adversaire} vous défie aux dames !',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    )),
                const SizedBox(height: 8),
                Text('Mise : ${partie.mise} points  •  Gain si victoire : ${partie.gainPotentiel} points',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.85),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    )),
                const SizedBox(height: 32),
                SizedBox(
                  width: 240,
                  child: DassbetButton(
                    label: _actionEnCours ? 'Patientez...' : 'Accepter le défi',
                    enabled: !_actionEnCours,
                    trailingIcon: Icons.check_rounded,
                    onTap: _accepter,
                  ),
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _actionEnCours ? null : _refuser,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text('Refuser',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        )),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAttenteEnvoyee(PartieDames partie) {
    return Column(
      children: [
        _buildTopBar(),
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 56, height: 56,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 4),
                ),
                const SizedBox(height: 20),
                Text('En attente de ${partie.adversaire}…',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    )),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildJeu(PartieDames partie) {
    final plateauAffiche = _plateauOptimiste ?? partie.plateau;
    final estMonTour = partie.cEstMonTour &&
        !_coupEnCours &&
        !_animationAdversaireEnCours;
    return Column(
      children: [
        _buildTopBar(onAbandon: _actionEnCours ? null : _abandonner),
        const SizedBox(height: 10),
        _buildInfosAdversaire(partie, estMonTour),
        const SizedBox(height: 14),
        Expanded(
          child: Center(
            child: PlateauDames(
              plateau: plateauAffiche,
              monCamp: partie.monCamp,
              caseSelectionnee: _caseSelectionnee,
              destinationsPossibles: _destinations,
              casesEnPrise: _casesEnPrise,
              caseAdversaire: _caseAdversaire,
              destinationAdversaire: _destinationAdversaire,
              casesEnPriseAdversaire: _casesEnPriseAdversaire,
              interactif: estMonTour,
              onTapCase: _onTapCase,
            ),
          ),
        ),
        const SizedBox(height: 14),
        RecapPartie(
          plateau: plateauAffiche,
          monCamp: partie.monCamp,
          nomAdversaire: partie.adversaire,
          mise: partie.mise,
          gainPotentiel: partie.gainPotentiel,
        ),
      ],
    );
  }

  /// Barre d'infos sur l'adversaire — le point coloré indique
  /// simplement à qui c'est le tour (vert = vous, orange = l'autre),
  /// le plateau se charge de montrer *ce qui* se joue.
  Widget _buildInfosAdversaire(PartieDames partie, bool estMonTour) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.28)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.22),
              shape: BoxShape.circle,
            ),
            child: Icon(
              partie.contreRobot ? Icons.smart_toy_rounded : Icons.person_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(partie.adversaire,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                )),
          ),
          const SizedBox(width: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: estMonTour
                  ? const Color(0xFF36D86A)
                  : DamesTheme.reflexionAdverse,
              boxShadow: [
                BoxShadow(
                  color: (estMonTour
                          ? const Color(0xFF36D86A)
                          : DamesTheme.reflexionAdverse)
                      .withOpacity(0.7),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text('Mise ${partie.mise}',
              style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.9),
                fontWeight: FontWeight.w700,
                fontSize: 13,
              )),
        ],
      ),
    );
  }

  Widget _buildResultat(PartieDames partie) {
    IconData icone;
    Color couleur;
    String titre;
    String message;
    bool victoire = true;

    if (partie.statut == 'annulee') {
      icone = Icons.cancel_rounded;
      couleur = Colors.white.withOpacity(0.85);
      titre = 'Invitation annulée';
      message = 'Cette partie a été annulée.';
    } else if (partie.estNulle) {
      icone = Icons.handshake_rounded;
      couleur = const Color(0xFFFFC400);
      titre = 'PARTIE NULLE';
      message = 'Votre mise de ${partie.mise} points vous a été remboursée.';
    } else if (partie.jaiGagne) {
      icone = Icons.emoji_events_rounded;
      couleur = const Color(0xFF36D86A);
      titre = 'VICTOIRE !';
      message = 'Vous remportez ${partie.gainPotentiel} points.';
    } else {
      icone = Icons.sentiment_dissatisfied_rounded;
      couleur = const Color(0xFFE84C4C);
      titre = 'DÉFAITE';
      message = 'Vous perdez votre mise de ${partie.mise} points.';
      victoire = false;
    }

    return ResultatOverlay(
      icone: icone,
      couleur: couleur,
      titre: titre,
      message: message,
      victoire: victoire,
      afficherRejouer: partie.statut != 'annulee',
      rejouerEnCours: _actionEnCours,
      onRetour: () => Navigator.of(context).popUntil((r) => r.isFirst),
      onRejouer: () => _rejouer(partie),
    );
  }
}
