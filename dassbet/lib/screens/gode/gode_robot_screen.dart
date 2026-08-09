import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_storage.dart';
import '../../services/api_service.dart';
import '../../widgets/fond.dart';
import '../../widgets/dassbet_widgets.dart';
import '../../widgets/dames/selecteur_mise.dart';
import '../../models/partie_gode.dart';
import 'gode_jeu_screen.dart';

class GodeRobotScreen extends StatefulWidget {
  const GodeRobotScreen({super.key});

  @override
  State<GodeRobotScreen> createState() => _GodeRobotScreenState();
}

class _GodeRobotScreenState extends State<GodeRobotScreen> {
  final _controllerMise = TextEditingController(text: '100');
  int _points = 0;
  bool _enCours = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _chargerPoints();
  }

  Future<void> _chargerPoints() async {
    final points = await AuthStorage.lirePoints();
    if (!mounted) return;
    setState(() => _points = points);
  }

  @override
  void dispose() {
    _controllerMise.dispose();
    super.dispose();
  }

  Future<void> _commencer() async {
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
      _enCours = true;
      _erreur = null;
    });

    final result = await ApiService.godeCreerPartieRobot(mise: mise);

    if (!mounted) return;
    setState(() => _enCours = false);

    if (result.ok && result.data != null) {
      final partie =
          PartieGode.fromJson(result.data!['partie'] as Map<String, dynamic>);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => GodeJeuScreen(
            partieId: partie.id,
            partieInitiale: partie,
          ),
        ),
      );
    } else {
      setState(() => _erreur = result.erreur ?? 'Impossible de créer la partie.');
    }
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
            Text('CONTRE LE ROBOT',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 24,
                )),
            const SizedBox(height: 8),
            Text(
              'Pas de stratégie ici : vous lancez chacun 2 dés, le plus haut score empoche la mise.',
              style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.85),
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 28),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelecteurMise(
                      controller: _controllerMise,
                      pointsDisponibles: _points,
                      onRecharge: _chargerPoints,
                    ),
                    if (_erreur != null) ...[
                      const SizedBox(height: 14),
                      DassbetErrorHint(text: _erreur!),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            DassbetButton(
              label: _enCours ? 'Création...' : 'Commencer la partie',
              enabled: !_enCours,
              trailingIcon: Icons.casino_rounded,
              onTap: _commencer,
            ),
          ],
        ),
      ),
    );
  }
}
