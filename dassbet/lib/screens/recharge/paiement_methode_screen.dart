import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/pack_recharge.dart';
import '../../../models/methode_paiement.dart';
import '../../../widgets/fond.dart';
import '../../../widgets/dassbet_widgets.dart';
import 'paiement_traitement_screen.dart';

/// Étape 2 : choix du moyen de paiement mobile money.
/// Front uniquement — aucune API n'est appelée, le bouton "Payer" ouvre
/// juste un écran de traitement simulé.
class PaiementMethodeScreen extends StatefulWidget {
  final PackRecharge pack;

  const PaiementMethodeScreen({super.key, required this.pack});

  @override
  State<PaiementMethodeScreen> createState() => _PaiementMethodeScreenState();
}

class _PaiementMethodeScreenState extends State<PaiementMethodeScreen> {
  String? _methodeSelectionnee;

  @override
  Widget build(BuildContext context) {
    final pack = widget.pack;

    return Fond(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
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
            const SizedBox(height: 16),
            Text('MOYEN DE PAIEMENT',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  letterSpacing: 0.3,
                )),
            const SizedBox(height: 4),
            Text(
              'Choisissez comment vous voulez payer.',
              style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.85),
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            _buildRecapPack(pack),
            const SizedBox(height: 22),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: kMethodesPaiement.map((methode) {
                    final selectionnee = _methodeSelectionnee == methode.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _TuileMethode(
                        methode: methode,
                        selectionnee: selectionnee,
                        onTap: () =>
                            setState(() => _methodeSelectionnee = methode.id),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            DassbetButton(
              label: _methodeSelectionnee == null
                  ? 'Choisissez un moyen de paiement'
                  : 'Payer ${pack.prixF} F',
              trailingIcon: Icons.lock_rounded,
              enabled: _methodeSelectionnee != null,
              onTap: () {
                final methode = kMethodesPaiement
                    .firstWhere((m) => m.id == _methodeSelectionnee);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => PaiementTraitementScreen(
                      pack: pack,
                      methode: methode,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecapPack(PackRecharge pack) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.28)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFD700), Color(0xFFFF9A00)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.monetization_on_rounded,
                color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${pack.pieces} pièces',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    )),
                Text('Recharge Dassbet',
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.75),
                      fontWeight: FontWeight.w500,
                      fontSize: 11.5,
                    )),
              ],
            ),
          ),
          Text('${pack.prixF} F',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 17,
              )),
        ],
      ),
    );
  }
}

class _TuileMethode extends StatelessWidget {
  final MethodePaiement methode;
  final bool selectionnee;
  final VoidCallback onTap;

  const _TuileMethode({
    required this.methode,
    required this.selectionnee,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: selectionnee ? Colors.white : Colors.white.withOpacity(0.14),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selectionnee
                ? const Color(0xFFFFC400)
                : Colors.white.withOpacity(0.26),
            width: selectionnee ? 2.2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: methode.couleur,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: methode.couleur.withOpacity(0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  methode.imagePath,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Center(
                    child: Text(
                      methode.sigle,
                      style: GoogleFonts.poppins(
                        color: methode.couleurTexte,
                        fontWeight: FontWeight.w900,
                        fontSize: methode.sigle.length > 3 ? 10.5 : 13,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(methode.nom,
                  style: GoogleFonts.poppins(
                    color: selectionnee
                        ? DassbetColors.orangeDark
                        : Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  )),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selectionnee
                    ? const Color(0xFFFFC400)
                    : Colors.transparent,
                border: Border.all(
                  color: selectionnee
                      ? const Color(0xFFFFC400)
                      : Colors.white.withOpacity(0.6),
                  width: 2,
                ),
              ),
              child: selectionnee
                  ? const Icon(Icons.check_rounded,
                      color: Colors.white, size: 15)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
