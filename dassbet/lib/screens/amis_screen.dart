import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_storage.dart';
import '../services/api_service.dart';
import '../models/ami.dart';
import '../models/partie_dames.dart';
import '../models/partie_gode.dart';
import '../widgets/fond.dart';
import '../widgets/navbar.dart';
import '../widgets/app_header.dart';
import '../widgets/dassbet_widgets.dart';
import '../widgets/dames/selecteur_mise.dart';
import 'inviter_amis_screen.dart';
import 'recharge/recharge_screen.dart';
import 'dames/dames_attente_invitation_screen.dart';
import 'gode/gode_attente_invitation_screen.dart';

class AmisScreen extends StatefulWidget {
  const AmisScreen({super.key});

  @override
  State<AmisScreen> createState() => _AmisScreenState();
}

class _AmisScreenState extends State<AmisScreen> {
  int _navIndex = 1;

  String _prenom = '';
  int _points = 0;

  bool _chargement = true;
  String? _erreur;
  List<Ami> _amis = [];

  @override
  void initState() {
    super.initState();
    _chargerUtilisateur();
    _chargerAmis();
  }

  Future<void> _chargerUtilisateur() async {
    final prenom = await AuthStorage.lirePrenom();
    final points = await AuthStorage.lirePoints();

    if (!mounted) return;
    setState(() {
      _prenom = prenom ?? '';
      _points = points;
    });
  }

  Future<void> _chargerAmis() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });

    final result = await ApiService.amis();

    if (!mounted) return;

    if (result.ok && result.data != null) {
      final liste = (result.data!['amis'] as List<dynamic>? ?? [])
          .map((j) => Ami.fromJson(j as Map<String, dynamic>))
          .toList();
      setState(() {
        _amis = liste;
        _chargement = false;
      });
    } else {
      setState(() {
        _erreur = result.erreur ?? 'Impossible de charger vos amis.';
        _chargement = false;
      });
    }
  }

  /// Choisit le jeu, puis la mise, puis envoie le défi à l'ami et ouvre
  /// l'écran d'attente correspondant.
  Future<void> _defier(Ami ami) async {
    final jeu = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _FeuilleChoixJeu(),
    );
    if (jeu == null || !mounted) return;

    final controller = TextEditingController(text: '100');
    final mise = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _FeuilleMise(
        titre: 'Défier ${ami.prenom}',
        controller: controller,
        pointsDisponibles: _points,
      ),
    );
    if (mise == null || !mounted) return;

    if (jeu == 'dames') {
      final result =
          await ApiService.damesInviterAmi(amitieId: ami.amitieId, mise: mise);
      if (!mounted) return;
      if (result.ok && result.data != null) {
        final partie = PartieDames.fromJson(
            result.data!['partie'] as Map<String, dynamic>);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => DamesAttenteInvitationScreen(
                partieId: partie.id, adversaire: ami.prenom),
          ),
        );
      } else {
        _afficherErreur(result.erreur);
      }
    } else {
      final result =
          await ApiService.godeInviterAmi(amitieId: ami.amitieId, mise: mise);
      if (!mounted) return;
      if (result.ok && result.data != null) {
        final partie = PartieGode.fromJson(
            result.data!['partie'] as Map<String, dynamic>);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => GodeAttenteInvitationScreen(
                partieId: partie.id, adversaire: ami.prenom),
          ),
        );
      } else {
        _afficherErreur(result.erreur);
      }
    }
  }

  void _afficherErreur(String? erreur) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(erreur ?? 'Impossible d’envoyer le défi.'),
        backgroundColor: const Color(0xFFE84C4C),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Column(
        children: [
          AppHeader(
            prenom: _prenom,
            points: _points,
            onAddTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RechargeScreen()),
              ).then((_) => _chargerUtilisateur());
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 30, 20, 8),
            child: Row(
              children: [
                const SizedBox(width: 38),
                Expanded(
                  child: Text(
                    'MES AMIS',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 21,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const InviterAmisScreen()),
                  ),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.20),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.person_add_alt_1_rounded,
                        color: Colors.white, size: 18),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody()),
          NavBar(
            currentIndex: _navIndex,
            onTap: (i) => setState(() => _navIndex = i),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_chargement) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (_erreur != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DassbetErrorHint(text: _erreur!),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _chargerAmis,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 10),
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
        ),
      );
    }

    if (_amis.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.people_outline_rounded,
                  color: Colors.white.withOpacity(0.85), size: 48),
              const SizedBox(height: 12),
              Text(
                'Vous n’avez pas encore d’amis',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Invitez vos proches pour jouer ensemble !',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.8),
                  fontWeight: FontWeight.w400,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final enLigne = _amis.where((a) => a.enLigne).toList();
    final horsLigne = _amis.where((a) => !a.enLigne).toList();

    return RefreshIndicator(
      onRefresh: _chargerAmis,
      color: DassbetColors.orangeDark,
      child: ListView(
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          if (enLigne.isNotEmpty) ...[
            Text('AMIS EN LIGNE', style: DS.label(size: 11)),
            const SizedBox(height: 10),
            ...enLigne.map((a) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _AmiTile(ami: a, onDefier: () => _defier(a)),
                )),
          ],
          if (horsLigne.isNotEmpty) ...[
            if (enLigne.isNotEmpty) const SizedBox(height: 10),
            Text('AMIS HORS LIGNE', style: DS.label(size: 11)),
            const SizedBox(height: 10),
            ...horsLigne.map((a) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _AmiTile(ami: a, onDefier: null),
                )),
          ],
        ],
      ),
    );
  }
}

// ── Ligne d'un ami ────────────────────────────────────────────────

class _AmiTile extends StatefulWidget {
  final Ami ami;
  /// null pour un ami hors ligne (pas de défi possible dans l'immédiat).
  final Future<void> Function()? onDefier;

  const _AmiTile({required this.ami, required this.onDefier});

  @override
  State<_AmiTile> createState() => _AmiTileState();
}

class _AmiTileState extends State<_AmiTile> {
  bool _envoiEnCours = false;

  Future<void> _defier() async {
    if (_envoiEnCours || widget.onDefier == null) return;
    setState(() => _envoiEnCours = true);
    await widget.onDefier!();
    if (!mounted) return;
    setState(() => _envoiEnCours = false);
  }

  @override
  Widget build(BuildContext context) {
    final ami = widget.ami;
    final actif = widget.onDefier != null;
    final initiale =
        ami.prenom.isNotEmpty ? ami.prenom[0].toUpperCase() : '?';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar avec pastille "en ligne"
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: actif
                        ? const [Color(0xFF3FA9E8), Color(0xFF1E6FD9)]
                        : [Colors.grey.shade400, Colors.grey.shade600],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  initiale,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              if (ami.enLigne)
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: const Color(0xFF36D86A),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),

          // Prénom + statut
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ami.prenom,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: const Color(0xFF2A2A2A),
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  ami.statutTexte,
                  style: GoogleFonts.poppins(
                    color: ami.enLigne
                        ? const Color(0xFF1F9E45)
                        : const Color(0xFF8A8A8A),
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),

          // Bouton "Défier" — seulement pour les amis en ligne.
          if (actif)
            GestureDetector(
              onTap: _envoiEnCours ? null : _defier,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(_envoiEnCours ? 0.6 : 1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: DassbetColors.orangeDark),
                ),
                child: _envoiEnCours
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: DassbetColors.orangeDark,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.sports_esports_rounded,
                              color: DassbetColors.orangeDark, size: 15),
                          const SizedBox(width: 5),
                          Text(
                            'Défier',
                            style: GoogleFonts.poppins(
                              color: DassbetColors.orangeDark,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Feuille de choix du jeu auquel défier l'ami (Dames ou Godé).
class _FeuilleChoixJeu extends StatelessWidget {
  const _FeuilleChoixJeu();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFAA00), Color(0xFFFF6500)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choisissez un jeu',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                )),
            const SizedBox(height: 16),
            _OptionJeu(
              label: 'Dames',
              icone: Icons.grid_4x4_rounded,
              couleurs: const [Color(0xFFE0A23B), Color(0xFF8B5A1E)],
              onTap: () => Navigator.of(context).pop('dames'),
            ),
            const SizedBox(height: 12),
            _OptionJeu(
              label: 'Le Godé',
              icone: Icons.casino_rounded,
              couleurs: const [Color(0xFFE8E8E8), Color(0xFFB0B0B0)],
              onTap: () => Navigator.of(context).pop('gode'),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionJeu extends StatelessWidget {
  final String label;
  final IconData icone;
  final List<Color> couleurs;
  final VoidCallback onTap;

  const _OptionJeu({
    required this.label,
    required this.icone,
    required this.couleurs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: couleurs,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Icon(icone, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 14),
              Text(
                label,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const Spacer(),
              const Icon(Icons.arrow_forward_ios_rounded,
                  color: Colors.white, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

/// Feuille de sélection de la mise avant d'envoyer le défi.
class _FeuilleMise extends StatefulWidget {
  final String titre;
  final TextEditingController controller;
  final int pointsDisponibles;

  const _FeuilleMise({
    required this.titre,
    required this.controller,
    required this.pointsDisponibles,
  });

  @override
  State<_FeuilleMise> createState() => _FeuilleMiseState();
}

class _FeuilleMiseState extends State<_FeuilleMise> {
  String? _erreur;
  late int _points;

  @override
  void initState() {
    super.initState();
    _points = widget.pointsDisponibles;
  }

  Future<void> _rafraichirPoints() async {
    final p = await AuthStorage.lirePoints();
    if (mounted) setState(() => _points = p);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFAA00), Color(0xFFFF6500)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.titre,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                )),
            const SizedBox(height: 16),
            SelecteurMise(
              controller: widget.controller,
              pointsDisponibles: _points,
              onRecharge: _rafraichirPoints,
            ),
            if (_erreur != null) ...[
              const SizedBox(height: 12),
              DassbetErrorHint(text: _erreur!),
            ],
            const SizedBox(height: 18),
            DassbetButton(
              label: 'Envoyer le défi',
              trailingIcon: Icons.send_rounded,
              onTap: () {
                final mise = int.tryParse(widget.controller.text) ?? 0;
                if (mise <= 0) {
                  setState(() => _erreur = 'Entrez une mise valide.');
                  return;
                }
                if (mise > _points) {
                  setState(() => _erreur = 'Points insuffisants.');
                  return;
                }
                Navigator.of(context).pop(mise);
              },
            ),
          ],
        ),
      ),
    );
  }
}
