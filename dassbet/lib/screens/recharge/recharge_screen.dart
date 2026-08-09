import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/pack_recharge.dart';
import '../../../services/auth_storage.dart';
import '../../../widgets/fond.dart';
import '../../../widgets/dassbet_widgets.dart';
import 'paiement_methode_screen.dart';

/// Écran de recharge de pièces — grille de packs façon TikTok, avec un
/// montant personnalisé en option. Front uniquement : aucune API n'est
/// appelée ici, on transmet juste le pack choisi à l'étape de paiement.
class RechargeScreen extends StatefulWidget {
  const RechargeScreen({super.key});

  @override
  State<RechargeScreen> createState() => _RechargeScreenState();
}

class _RechargeScreenState extends State<RechargeScreen> {
  int _points = 0;
  PackRecharge? _packSelectionne;
  final _controllerPersonnalise = TextEditingController();
  bool _montantPersonnaliseActif = false;

  @override
  void initState() {
    super.initState();
    AuthStorage.lirePoints().then((p) {
      if (mounted) setState(() => _points = p);
    });
  }

  @override
  void dispose() {
    _controllerPersonnalise.dispose();
    super.dispose();
  }

  PackRecharge? get _packPersonnalise {
    final pieces = int.tryParse(_controllerPersonnalise.text);
    if (pieces == null || pieces <= 0) return null;
    // Même taux indicatif que le plus petit pack (2 F / pièce), pour un
    // aperçu cohérent — le vrai calcul sera fait côté serveur.
    return PackRecharge(pieces: pieces, prixF: pieces * 2);
  }

  void _continuer(PackRecharge pack) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaiementMethodeScreen(pack: pack),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
            Text('RECHARGER MES PIÈCES',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  letterSpacing: 0.3,
                )),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.monetization_on_rounded,
                    color: Colors.white, size: 16),
                const SizedBox(width: 6),
                Text('Solde actuel : ${_format(_points)} pièces',
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    )),
              ],
            ),
            const SizedBox(height: 22),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: kPacksRecharge.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 0.92,
                      ),
                      itemBuilder: (_, i) {
                        final pack = kPacksRecharge[i];
                        final selectionne = !_montantPersonnaliseActif &&
                            _packSelectionne == pack;
                        return _CartePack(
                          pack: pack,
                          selectionne: selectionne,
                          onTap: () => setState(() {
                            _montantPersonnaliseActif = false;
                            _packSelectionne = pack;
                          }),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    _CarteMontantPersonnalise(
                      controller: _controllerPersonnalise,
                      selectionne: _montantPersonnaliseActif,
                      onTap: () => setState(() {
                        _montantPersonnaliseActif = true;
                        _packSelectionne = null;
                      }),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(Icons.shield_rounded,
                            color: Colors.white.withOpacity(0.75), size: 15),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Paiement sécurisé via Orange Money, MTN Money, Moov Money ou Wave.',
                            style: GoogleFonts.poppins(
                              color: Colors.white.withOpacity(0.75),
                              fontWeight: FontWeight.w500,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            DassbetButton(
              label: _libelleBouton(),
              trailingIcon: Icons.arrow_forward_rounded,
              enabled: _peutContinuer(),
              onTap: () {
                final pack = _montantPersonnaliseActif
                    ? _packPersonnalise
                    : _packSelectionne;
                if (pack != null) _continuer(pack);
              },
            ),
          ],
        ),
      ),
    );
  }

  bool _peutContinuer() {
    if (_montantPersonnaliseActif) return _packPersonnalise != null;
    return _packSelectionne != null;
  }

  String _libelleBouton() {
    final pack =
        _montantPersonnaliseActif ? _packPersonnalise : _packSelectionne;
    if (pack == null) return 'Choisissez un montant';
    return 'Continuer • ${_format(pack.prixF)} F';
  }

  static String _format(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i != 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _CartePack extends StatelessWidget {
  final PackRecharge pack;
  final bool selectionne;
  final VoidCallback onTap;

  const _CartePack({
    required this.pack,
    required this.selectionne,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
          color: selectionne
              ? Colors.white
              : Colors.white.withOpacity(0.16),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selectionne
                ? const Color(0xFFFFC400)
                : Colors.white.withOpacity(0.28),
            width: selectionne ? 2.2 : 1,
          ),
          boxShadow: selectionne
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFD700), Color(0xFFFF9A00)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFF9A00).withOpacity(0.4),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.monetization_on_rounded,
                          color: Colors.white, size: 19),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text('${pack.pieces}',
                    style: GoogleFonts.poppins(
                      color: selectionne
                          ? DassbetColors.orangeDark
                          : Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                    )),
                Text('pièces',
                    style: GoogleFonts.poppins(
                      color: selectionne
                          ? DassbetColors.orangeDark.withOpacity(0.7)
                          : Colors.white.withOpacity(0.8),
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5,
                    )),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: selectionne
                        ? const Color(0xFFFFF1D6)
                        : Colors.white.withOpacity(0.20),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('${pack.prixF} F',
                      style: GoogleFonts.poppins(
                        color: selectionne
                            ? DassbetColors.orangeDark
                            : Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      )),
                ),
              ],
            ),
            if (pack.badge != null)
              Positioned(
                top: -16,
                right: -12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE84C4C),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Text(pack.badge!,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 9.5,
                      )),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CarteMontantPersonnalise extends StatelessWidget {
  final TextEditingController controller;
  final bool selectionne;
  final VoidCallback onTap;
  final ValueChanged<String> onChanged;

  const _CarteMontantPersonnalise({
    required this.controller,
    required this.selectionne,
    required this.onTap,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selectionne ? Colors.white : Colors.white.withOpacity(0.14),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selectionne
                ? const Color(0xFFFFC400)
                : Colors.white.withOpacity(0.26),
            width: selectionne ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.edit_rounded,
                color:
                    selectionne ? DassbetColors.orangeDark : Colors.white,
                size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller,
                onTap: onTap,
                onChanged: onChanged,
                keyboardType: TextInputType.number,
                style: GoogleFonts.poppins(
                  color: selectionne ? DassbetColors.orangeDark : Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: 'Montant personnalisé (en pièces)',
                  hintStyle: GoogleFonts.poppins(
                    color: selectionne
                        ? DassbetColors.orangeDark.withOpacity(0.5)
                        : Colors.white.withOpacity(0.7),
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
