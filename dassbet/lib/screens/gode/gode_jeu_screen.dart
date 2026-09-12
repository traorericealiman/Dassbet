import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_storage.dart';
import '../../services/api_service.dart';
import '../../services/son_service.dart';
import '../../models/partie_gode.dart';
import '../../widgets/fond.dart';
import '../../widgets/dassbet_widgets.dart';
import '../../widgets/gode/de_widget.dart';
import '../../widgets/resultat_overlay.dart';
import 'gode_choix_adversaire_screen.dart';

class GodeJeuScreen extends StatefulWidget {
  final String partieId;
  final PartieGode? partieInitiale;

  const GodeJeuScreen({
    super.key,
    required this.partieId,
    this.partieInitiale,
  });

  @override
  State<GodeJeuScreen> createState() => _GodeJeuScreenState();
}

class _GodeJeuScreenState extends State<GodeJeuScreen> {
  PartieGode? _partie;
  bool _chargement = true;
  String? _erreur;

  bool _lancerEnCours = false;
  bool _actionEnCours = false;

  // ── État visuel des dés (indépendant du state serveur, pour l'animation) ──
  List<int>? _mesDes;
  List<int>? _advDes;
  bool _monDeRoule = false;
  bool _advDeRoule = false;
  bool _sequenceEnCours = false; // vrai pendant la révélation animée d'une manche

  Timer? _timer;
  bool _sonActif = SonService.instance.sonActif;

  static const _dureeRoulement = Duration(milliseconds: 1700);
  static const _pauseAvantAdversaire = Duration(milliseconds: 500);
  static const _pauseApresResultatManche = Duration(milliseconds: 1600);

  @override
  void initState() {
    super.initState();
    if (widget.partieInitiale != null) {
      _partie = widget.partieInitiale;
      _mesDes = widget.partieInitiale!.monLancer;
      _chargement = false;
    } else {
      _charger();
    }
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _rafraichir());
  }

  @override
  void dispose() {
    _timer?.cancel();
    SonService.instance.arreterRoulement();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    final result = await ApiService.godeEtatPartie(widget.partieId);
    if (!mounted) return;

    if (result.ok && result.data != null) {
      final partie =
          PartieGode.fromJson(result.data!['partie'] as Map<String, dynamic>);
      setState(() {
        _partie = partie;
        _mesDes = partie.monLancer;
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
    if (!mounted || _lancerEnCours || _actionEnCours || _sequenceEnCours) return;
    if (_partie == null || _partie!.estTerminee) return;

    final result = await ApiService.godeEtatPartie(widget.partieId);
    if (!mounted || result.data == null) return;

    final nouvellePartie =
        PartieGode.fromJson(result.data!['partie'] as Map<String, dynamic>);

    if (nouvellePartie.manches.length > _partie!.manches.length) {
      // L'adversaire (humain) vient de lancer et a clos la manche pendant
      // qu'on attendait : on rejoue la révélation pour la voir aussi.
      await _resoudreManche(nouvellePartie);
    } else if (nouvellePartie.statut != _partie!.statut ||
        nouvellePartie.adversaireALance != _partie!.adversaireALance) {
      setState(() => _partie = nouvellePartie);
    }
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

  // ── Lancer les dés ───────────────────────────────────────────

  Future<void> _lancer() async {
    if (_partie == null || !_partie!.cEstAMoiDeLancer || _lancerEnCours) return;

    setState(() {
      _lancerEnCours = true;
      _monDeRoule = true;
      _mesDes = null;
    });
    SonService.instance.demarrerRoulement();

    final debut = DateTime.now();
    final result = await ApiService.godeLancer(widget.partieId);
    if (!mounted) return;

    // On laisse toujours le dé "rouler" un minimum de temps, même si le
    // serveur a répondu très vite (surtout sensible contre le robot).
    final ecoule = DateTime.now().difference(debut);
    final attente = _dureeRoulement - ecoule;
    if (attente > Duration.zero) await Future.delayed(attente);
    if (!mounted) return;

    if (!result.ok || result.data == null) {
      SonService.instance.arreterRoulement();
      setState(() {
        _lancerEnCours = false;
        _monDeRoule = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.erreur ?? 'Lancer impossible, actualisation…'),
          backgroundColor: const Color(0xFFE84C4C),
        ),
      );
      _charger();
      return;
    }

    final apres =
        PartieGode.fromJson(result.data!['partie'] as Map<String, dynamic>);

    SonService.instance.arreterRoulement();
    SonService.instance.jouerPose();

    if (apres.manches.length > (_partie?.manches.length ?? 0)) {
      // Ma manche est celle qui clôt le tour (robot, ou 2e joueur humain) :
      // on affiche déjà mes dés (dans le même setState que l'arrêt du
      // roulement, pour que le rebond de stabilisation montre la bonne
      // valeur), puis on enchaîne sur la révélation adverse.
      final camp = apres.monCamp;
      final derniere = apres.manches.last;
      setState(() {
        _lancerEnCours = false;
        _monDeRoule = false;
        _mesDes = camp == 'j1' ? derniere.j1 : derniere.j2;
      });
      await _resoudreManche(apres, mesDesDejaConnus: true);
    } else {
      // En attente qu'un adversaire humain lance à son tour.
      setState(() {
        _lancerEnCours = false;
        _monDeRoule = false;
        _mesDes = apres.monLancer;
        _partie = apres;
      });
    }
  }

  /// Joue la séquence d'animation de fin de manche (révélation de
  /// l'adversaire, pause sur le résultat) puis applique le nouvel état
  /// de la partie (nouvelle manche si égalité, écran de résultat sinon).
  Future<void> _resoudreManche(PartieGode apres,
      {bool mesDesDejaConnus = false}) async {
    if (!mounted) return;
    setState(() => _sequenceEnCours = true);

    final camp = apres.monCamp;
    final derniere = apres.manches.last;
    final mesDesRonde = camp == 'j1' ? derniere.j1 : derniere.j2;
    final advDesRonde = camp == 'j1' ? derniere.j2 : derniere.j1;

    if (!mesDesDejaConnus) {
      // On n'a pas encore vu mes propres dés de cette manche (cas où la
      // révélation vient d'un rafraîchissement, pas de mon propre lancer).
      setState(() {
        _monDeRoule = true;
        _mesDes = null;
      });
      SonService.instance.demarrerRoulement();
      await Future.delayed(_dureeRoulement);
      if (!mounted) return;
      SonService.instance.arreterRoulement();
      SonService.instance.jouerPose();
      setState(() {
        _monDeRoule = false;
        _mesDes = mesDesRonde;
      });
    }

    await Future.delayed(_pauseAvantAdversaire);
    if (!mounted) return;

    setState(() {
      _advDeRoule = true;
      _advDes = null;
    });
    SonService.instance.demarrerRoulement();
    await Future.delayed(_dureeRoulement);
    if (!mounted) return;

    SonService.instance.arreterRoulement();
    SonService.instance.jouerPose();
    setState(() {
      _advDeRoule = false;
      _advDes = advDesRonde;
    });

    // Petit son de résultat (victoire / défaite / égalité) une fois les
    // deux dés révélés, pendant que le score reste affiché.
    if (apres.enCours) {
      SonService.instance.jouerEgalite();
    } else if (apres.jaiGagne) {
      SonService.instance.jouerVictoire();
    } else if (apres.statut != 'annulee') {
      SonService.instance.jouerDefaite();
    }

    // On laisse le résultat de la manche visible un instant avant
    // d'enchaîner (nouvelle manche en cas d'égalité, ou écran de résultat).
    await Future.delayed(_pauseApresResultatManche);
    if (!mounted) return;

    setState(() {
      _partie = apres;
      _sequenceEnCours = false;
      if (apres.enCours) {
        // Nouvelle manche (égalité) : on efface les dés affichés.
        _mesDes = null;
        _advDes = null;
      }
    });

    if (apres.estTerminee) _rafraichirSolde();
  }

  // ── Invitation (ami) ────────────────────────────────────────

  Future<void> _accepter() async {
    setState(() => _actionEnCours = true);
    final result = await ApiService.godeAccepterInvitation(widget.partieId);
    if (!mounted) return;
    setState(() => _actionEnCours = false);

    if (result.ok && result.data != null) {
      setState(() {
        _partie =
            PartieGode.fromJson(result.data!['partie'] as Map<String, dynamic>);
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
    final result = await ApiService.godeRefuserInvitation(widget.partieId);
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
    final result = await ApiService.godeAbandonner(widget.partieId);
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

  /// Relance directement une nouvelle partie contre le robot avec la même
  /// mise : pas de retour au menu. Pour une partie contre un ami ou via le
  /// matchmaking, on ne connaît pas assez le contexte pour la relancer à
  /// l'identique, donc on renvoie vers le choix d'adversaire.
  Future<void> _rejouer(PartieGode partie) async {
    if (_actionEnCours) return;

    if (!partie.contreRobot) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const GodeChoixAdversaireScreen()),
        (r) => r.isFirst,
      );
      return;
    }

    setState(() => _actionEnCours = true);
    final result = await ApiService.godeCreerPartieRobot(mise: partie.mise);
    if (!mounted) return;
    setState(() => _actionEnCours = false);

    if (result.ok && result.data != null) {
      final nouvellePartie =
          PartieGode.fromJson(result.data!['partie'] as Map<String, dynamic>);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => GodeJeuScreen(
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
      _partie != null && _partie!.estTerminee && !_sequenceEnCours && !_chargement;

  @override
  Widget build(BuildContext context) {
    // L'écran de résultat s'affiche en plein écran, sans la marge/le fond
    // orange habituel, pour un effet "grand format" bien plus marquant.
    if (_afficheResultatPleinEcran) {
      return Scaffold(body: _buildBody());
    }

    return Fond(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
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

    // On reste sur l'écran de jeu tant que la révélation de la manche
    // n'est pas terminée, même si `partie` (source serveur) est déjà
    // marquée terminée — ça évite de "sauter" l'animation des dés.
    if (partie.estTerminee && !_sequenceEnCours) {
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
        const SizedBox(width: 10),
        GestureDetector(
          onTap: () {
            final nouveauSonActif = !_sonActif;
            SonService.instance.activerSon(nouveauSonActif);
            setState(() => _sonActif = nouveauSonActif);
          },
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.22),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _sonActif ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              color: Colors.white,
              size: 18,
            ),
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

  Widget _buildInvitationRecue(PartieGode partie) {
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
                  child: const Icon(Icons.casino_rounded,
                      color: Colors.white, size: 40),
                ),
                const SizedBox(height: 20),
                Text('${partie.adversaire} vous défie au Godé !',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    )),
                const SizedBox(height: 8),
                Text(
                  'Mise : ${partie.mise} points  •  Gain si victoire : ${partie.gainPotentiel} points',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.85),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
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

  Widget _buildAttenteEnvoyee(PartieGode partie) {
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

  Widget _buildJeu(PartieGode partie) {
    return Column(
      children: [
        _buildTopBar(onAbandon: _actionEnCours ? null : _abandonner),
        const SizedBox(height: 10),
        _buildInfosAdversaire(partie),
        const SizedBox(height: 8),
        if (partie.manches.isNotEmpty) ...[
          _buildHistorique(partie),
          const SizedBox(height: 8),
        ],
        Expanded(
          child: Center(
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              decoration: BoxDecoration(
                gradient: const RadialGradient(
                  center: Alignment.topCenter,
                  radius: 1.3,
                  colors: [Color(0xFF1E7A4C), Color(0xFF0E4E2E)],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: const Color(0xFFC98A3B), width: 3),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: Colors.white.withOpacity(0.06),
                    blurRadius: 0,
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('ADVERSAIRE', style: DS.label(size: 11)),
                  const SizedBox(height: 12),
                  PaireDesAnimeeWidget(lancer: _advDeRoule, des: _advDes),
                  const SizedBox(height: 8),
                  Text(
                    _texteEtatAdversaire(partie),
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.75),
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5,
                    ),
                  ),
                  const SizedBox(height: 26),
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.16),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withOpacity(0.3)),
                    ),
                    child: Text('VS',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        )),
                  ),
                  const SizedBox(height: 26),
                  Text('VOUS', style: DS.label(size: 11)),
                  const SizedBox(height: 12),
                  PaireDesAnimeeWidget(lancer: _monDeRoule, des: _mesDes),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (partie.cEstAMoiDeLancer && !_lancerEnCours && !_sequenceEnCours)
          DassbetButton(
            label: 'Lancer les dés',
            trailingIcon: Icons.casino_rounded,
            onTap: _lancer,
          )
        else
          _buildStatutTour(partie),
      ],
    );
  }

  String _texteEtatAdversaire(PartieGode partie) {
    if (_advDeRoule) return 'Lance ses dés…';
    if (_advDes != null) return 'A lancé';
    if (partie.contreRobot) return 'Prêt à lancer';
    return partie.adversaireALance ? 'A déjà lancé ✓' : 'N\u2019a pas encore lancé';
  }

  Widget _buildInfosAdversaire(PartieGode partie) {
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

  Widget _buildHistorique(PartieGode partie) {
    return SizedBox(
      height: 30,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: partie.manches.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final m = partie.manches[i];
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            alignment: Alignment.center,
            child: Text(
              'Manche ${i + 1} : ${m.totalJ1}–${m.totalJ2} (égalité, relance)',
              style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.85),
                fontWeight: FontWeight.w600,
                fontSize: 11.5,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatutTour(PartieGode partie) {
    final String texte;
    if (_sequenceEnCours) {
      texte = _advDeRoule ? '${partie.adversaire} lance…' : 'Résultat de la manche…';
    } else if (_lancerEnCours) {
      texte = 'Lancer en cours…';
    } else {
      texte = 'En attente de ${partie.adversaire}…';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.18),
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 14, height: 14,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Text(texte,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
              )),
        ],
      ),
    );
  }

  Widget _buildResultat(PartieGode partie) {
    IconData icone;
    Color couleur;
    String titre;
    String message;
    bool victoire = false;

    final derniere = partie.derniereManche;

    if (partie.statut == 'annulee') {
      icone = Icons.cancel_rounded;
      couleur = Colors.white.withOpacity(0.85);
      titre = 'Invitation annulée';
      message = 'Cette partie a été annulée.';
    } else if (partie.jaiGagne) {
      icone = Icons.emoji_events_rounded;
      couleur = const Color(0xFF36D86A);
      titre = 'VICTOIRE !';
      message = derniere != null
          ? 'Score final : ${derniere.totalJ1}–${derniere.totalJ2}. Vous remportez ${partie.gainPotentiel} points.'
          : 'Vous remportez ${partie.gainPotentiel} points.';
      victoire = true;
    } else {
      icone = Icons.sentiment_dissatisfied_rounded;
      couleur = const Color(0xFFE84C4C);
      titre = 'DÉFAITE';
      message = derniere != null
          ? 'Score final : ${derniere.totalJ1}–${derniere.totalJ2}. Vous perdez votre mise de ${partie.mise} points.'
          : 'Vous perdez votre mise de ${partie.mise} points.';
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
