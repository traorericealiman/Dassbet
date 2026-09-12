import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_storage.dart';
import '../../services/api_service.dart';
import '../../widgets/fond.dart';
import '../../widgets/dassbet_widgets.dart';
import '../../widgets/dames/selecteur_mise.dart';
import '../../models/partie_dames.dart';
import 'dames_jeu_screen.dart';

class DamesRobotScreen extends StatefulWidget {
  const DamesRobotScreen({super.key});

  @override
  State<DamesRobotScreen> createState() => _DamesRobotScreenState();
}

class _DamesRobotScreenState extends State<DamesRobotScreen> {
  final _controllerMise = TextEditingController(text: '100');
  int _points = 0;
  String _niveau = 'moyen';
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

    final result =
        await ApiService.damesCreerPartieRobot(mise: mise, niveau: _niveau);

    if (!mounted) return;
    setState(() => _enCours = false);

    if (result.ok && result.data != null) {
      final partie =
          PartieDames.fromJson(result.data!['partie'] as Map<String, dynamic>);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => DamesJeuScreen(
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
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('NIVEAU DE DIFFICULTÉ', style: DS.label(size: 12)),
                    const SizedBox(height: 10),
                    _NiveauTile(
                      titre: 'Facile',
                      description: 'Coups aléatoires, idéal pour débuter',
                      icone: Icons.sentiment_satisfied_alt_rounded,
                      selected: _niveau == 'facile',
                      onTap: () => setState(() => _niveau = 'facile'),
                    ),
                    const SizedBox(height: 10),
                    _NiveauTile(
                      titre: 'Moyen',
                      description: 'Réfléchit plusieurs coups à l\u2019avance',
                      icone: Icons.psychology_alt_rounded,
                      selected: _niveau == 'moyen',
                      onTap: () => setState(() => _niveau = 'moyen'),
                    ),
                    const SizedBox(height: 10),
                    _NiveauTile(
                      titre: 'Difficile',
                      description: 'Calcule en profondeur, redoutable',
                      icone: Icons.local_fire_department_rounded,
                      selected: _niveau == 'difficile',
                      onTap: () => setState(() => _niveau = 'difficile'),
                    ),
                    const SizedBox(height: 28),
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
              trailingIcon: Icons.play_arrow_rounded,
              onTap: _commencer,
            ),
          ],
        ),
      ),
    );
  }
}

class _NiveauTile extends StatelessWidget {
  final String titre;
  final String description;
  final IconData icone;
  final bool selected;
  final VoidCallback onTap;

  const _NiveauTile({
    required this.titre,
    required this.description,
    required this.icone,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? DassbetColors.orangeDark : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(selected ? 0.12 : 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFFFF3E2)
                    : const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icone,
                  color: selected
                      ? DassbetColors.orangeDark
                      : const Color(0xFF6E6E6E),
                  size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titre,
                      style: GoogleFonts.poppins(
                        color: selected
                            ? DassbetColors.orangeDark
                            : const Color(0xFF2A2A2A),
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      )),
                  Text(description,
                      style: GoogleFonts.poppins(
                        color: selected
                            ? DassbetColors.orangeDark.withOpacity(0.85)
                            : const Color(0xFF707070),
                        fontWeight: FontWeight.w500,
                        fontSize: 11.5,
                      )),
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle_rounded,
                  color: DassbetColors.orangeDark, size: 20),
          ],
        ),
      ),
    );
  }
}
