import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_storage.dart';
import '../../services/api_service.dart';
import '../../models/ami.dart';
import '../../models/partie_dames.dart';
import '../../widgets/fond.dart';
import '../../widgets/dassbet_widgets.dart';
import '../../widgets/dames/selecteur_mise.dart';
import 'dames_robot_screen.dart';
import 'dames_matchmaking_screen.dart';
import 'dames_attente_invitation_screen.dart';

class DamesAmisScreen extends StatefulWidget {
  const DamesAmisScreen({super.key});

  @override
  State<DamesAmisScreen> createState() => _DamesAmisScreenState();
}

class _DamesAmisScreenState extends State<DamesAmisScreen> {
  bool _chargement = true;
  String? _erreur;
  List<Ami> _amis = [];
  int _points = 0;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });

    final points = await AuthStorage.lirePoints();
    final result = await ApiService.amis();

    if (!mounted) return;

    if (result.ok && result.data != null) {
      final liste = (result.data!['amis'] as List<dynamic>? ?? [])
          .map((j) => Ami.fromJson(j as Map<String, dynamic>))
          .toList();
      setState(() {
        _amis = liste;
        _points = points;
        _chargement = false;
      });
    } else {
      setState(() {
        _erreur = result.erreur ?? 'Impossible de charger vos amis.';
        _chargement = false;
      });
    }
  }

  Future<void> _ouvrirMiseEtInviter(Ami ami) async {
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

    final result = await ApiService.damesInviterAmi(
      amitieId: ami.amitieId,
      mise: mise,
    );

    if (!mounted) return;

    if (result.ok && result.data != null) {
      final partie =
          PartieDames.fromJson(result.data!['partie'] as Map<String, dynamic>);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => DamesAttenteInvitationScreen(partieId: partie.id, adversaire: ami.prenom),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.erreur ?? 'Impossible d\u2019envoyer l\u2019invitation.'),
          backgroundColor: const Color(0xFFE84C4C),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final enLigne = _amis.where((a) => a.enLigne).toList();
    final horsLigne = _amis.where((a) => !a.enLigne).toList();

    return Fond(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.maybePop(context),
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
              ],
            ),
            const SizedBox(height: 20),
            Text('DÉFIER UN AMI',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 24,
                )),
            const SizedBox(height: 4),
            Text(
              'Seuls vos amis en ligne peuvent être invités instantanément.',
              style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.85),
                fontWeight: FontWeight.w500,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(height: 20),
            Expanded(child: _buildBody(enLigne, horsLigne)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(List<Ami> enLigne, List<Ami> horsLigne) {
    if (_chargement) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }

    if (_erreur != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DassbetErrorHint(text: _erreur!),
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

    if (enLigne.isEmpty) {
      return SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.14),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withOpacity(0.25)),
              ),
              child: Column(
                children: [
                  Icon(Icons.wifi_off_rounded,
                      color: Colors.white.withOpacity(0.85), size: 40),
                  const SizedBox(height: 12),
                  Text(
                    _amis.isEmpty
                        ? 'Vous n\u2019avez pas encore d\u2019amis'
                        : 'Aucun ami en ligne pour le moment',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Vous pouvez jouer contre le robot ou trouver un adversaire aléatoire en attendant.',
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
            const SizedBox(height: 20),
            DassbetButton(
              label: 'Jouer contre le Robot',
              trailingIcon: Icons.smart_toy_rounded,
              onTap: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const DamesRobotScreen()),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                    builder: (_) => const DamesMatchmakingScreen()),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 15),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.4)),
                ),
                child: Text('Adversaire aléatoire en ligne',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    )),
              ),
            ),
            if (horsLigne.isNotEmpty) ...[
              const SizedBox(height: 28),
              Text('AMIS HORS LIGNE', style: DS.label(size: 11)),
              const SizedBox(height: 10),
              ...horsLigne.map((a) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _AmiTileDames(ami: a, onTap: null),
                  )),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _charger,
      color: DassbetColors.orangeDark,
      child: ListView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        children: [
          ...enLigne.map((a) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _AmiTileDames(ami: a, onTap: () => _ouvrirMiseEtInviter(a)),
              )),
          if (horsLigne.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('AMIS HORS LIGNE', style: DS.label(size: 11)),
            const SizedBox(height: 10),
            ...horsLigne.map((a) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _AmiTileDames(ami: a, onTap: null),
                )),
          ],
        ],
      ),
    );
  }
}

class _AmiTileDames extends StatelessWidget {
  final Ami ami;
  final VoidCallback? onTap;

  const _AmiTileDames({required this.ami, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final initiale = ami.prenom.isNotEmpty ? ami.prenom[0].toUpperCase() : '?';
    final actif = onTap != null;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(actif ? 0.08 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: actif
                          ? [const Color(0xFF3FA9E8), const Color(0xFF1E6FD9)]
                          : [Colors.grey.shade400, Colors.grey.shade600],
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(initiale,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      )),
                ),
                if (ami.enLigne)
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      width: 13,
                      height: 13,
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ami.prenom,
                      style: GoogleFonts.poppins(
                        color: actif
                            ? const Color(0xFF2A2A2A)
                            : const Color(0xFF8A8A8A),
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      )),
                  Text(ami.statutTexte,
                      style: GoogleFonts.poppins(
                        color: ami.enLigne
                            ? const Color(0xFF1F9E45)
                            : const Color(0xFF9E9E9E),
                        fontWeight: FontWeight.w600,
                        fontSize: 11.5,
                      )),
                ],
              ),
            ),
            if (actif)
              const Icon(Icons.sports_esports_rounded,
                  color: DassbetColors.orangeDark, size: 20),
          ],
        ),
      ),
    );
  }
}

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
              label: 'Envoyer l\u2019invitation',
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
