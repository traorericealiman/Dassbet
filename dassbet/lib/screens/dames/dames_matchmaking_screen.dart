import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_storage.dart';
import '../../services/api_service.dart';
import '../../models/partie_dames.dart';
import '../../widgets/fond.dart';
import '../../widgets/dassbet_widgets.dart';
import '../../widgets/dames/selecteur_mise.dart';
import 'dames_jeu_screen.dart';

class DamesMatchmakingScreen extends StatefulWidget {
  const DamesMatchmakingScreen({super.key});

  @override
  State<DamesMatchmakingScreen> createState() =>
      _DamesMatchmakingScreenState();
}

class _DamesMatchmakingScreenState extends State<DamesMatchmakingScreen> {
  final _controllerMise = TextEditingController(text: '100');
  int _points = 0;
  bool _recherche = false;
  String? _erreur;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    AuthStorage.lirePoints().then((p) {
      if (mounted) setState(() => _points = p);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controllerMise.dispose();
    super.dispose();
  }

  Future<void> _demarrerRecherche() async {
    final mise = int.tryParse(_controllerMise.text) ?? 0;
    if (mise <= 0) {
      setState(() => _erreur = 'Entrez une mise valide.');
      return;
    }
    if (mise > _points) {
      setState(() => _erreur = 'Points insuffisants pour cette mise.');
      return;
    }

    setState(() {
      _recherche = true;
      _erreur = null;
    });

    final result = await ApiService.damesRejoindreMatchmaking(mise);
    if (!mounted) return;

    if (!result.ok || result.data == null) {
      setState(() {
        _recherche = false;
        _erreur = result.erreur ?? 'Impossible de rejoindre la file d\u2019attente.';
      });
      return;
    }

    if (result.data!['statut'] == 'appariee') {
      _allerAuJeu(result.data!['partie'] as Map<String, dynamic>);
      return;
    }

    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _verifier());
  }

  Future<void> _verifier() async {
    final result = await ApiService.damesStatutMatchmaking();
    if (!mounted) return;

    if (result.ok && result.data != null && result.data!['statut'] == 'appariee') {
      _timer?.cancel();
      _allerAuJeu(result.data!['partie'] as Map<String, dynamic>);
    }
  }

  void _allerAuJeu(Map<String, dynamic> partieJson) {
    final partie = PartieDames.fromJson(partieJson);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            DamesJeuScreen(partieId: partie.id, partieInitiale: partie),
      ),
    );
  }

  Future<void> _annuler() async {
    _timer?.cancel();
    setState(() => _recherche = false);
    await ApiService.damesQuitterMatchmaking();
    if (!mounted) return;
    final points = await AuthStorage.lirePoints();
    if (mounted) setState(() => _points = points);
  }

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () async {
                    if (_recherche) await _annuler();
                    if (mounted) Navigator.maybePop(context);
                  },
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
            Text('ADVERSAIRE ALÉATOIRE',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                )),
            const SizedBox(height: 24),
            Expanded(
              child: _recherche ? _buildRecherche() : _buildFormulaire(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormulaire() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Vous serez apparié avec le premier joueur en ligne proposant la même mise.',
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.85),
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
          SelecteurMise(
            controller: _controllerMise,
            pointsDisponibles: _points,
            onRecharge: () async {
              final p = await AuthStorage.lirePoints();
              if (mounted) setState(() => _points = p);
            },
          ),
          if (_erreur != null) ...[
            const SizedBox(height: 14),
            DassbetErrorHint(text: _erreur!),
          ],
          const SizedBox(height: 26),
          DassbetButton(
            label: 'Chercher un adversaire',
            trailingIcon: Icons.search_rounded,
            onTap: _demarrerRecherche,
          ),
        ],
      ),
    );
  }

  Widget _buildRecherche() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 64,
            height: 64,
            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 4),
          ),
          const SizedBox(height: 24),
          Text('Recherche d\u2019un adversaire…',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              )),
          const SizedBox(height: 8),
          Text(
            'Mise : ${_controllerMise.text} F — vous serez notifié dès qu\u2019un joueur est trouvé.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.85),
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 32),
          GestureDetector(
            onTap: _annuler,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.20),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text('Annuler',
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
}
