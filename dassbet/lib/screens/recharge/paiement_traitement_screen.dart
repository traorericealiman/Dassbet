import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/pack_recharge.dart';
import '../../../models/methode_paiement.dart';
import '../../../services/auth_storage.dart';
import '../../../widgets/fond.dart';
import '../../../widgets/dassbet_widgets.dart';

enum _EtapePaiement { saisie, attente, succes }

/// Étape 3 : simulation du paiement (aucune API réelle n'est appelée —
/// c'est uniquement le parcours visuel qui est reproduit ici).
class PaiementTraitementScreen extends StatefulWidget {
  final PackRecharge pack;
  final MethodePaiement methode;

  const PaiementTraitementScreen({
    super.key,
    required this.pack,
    required this.methode,
  });

  @override
  State<PaiementTraitementScreen> createState() =>
      _PaiementTraitementScreenState();
}

class _PaiementTraitementScreenState extends State<PaiementTraitementScreen> {
  _EtapePaiement _etape = _EtapePaiement.saisie;
  final _controllerTelephone = TextEditingController();
  String? _erreur;

  @override
  void dispose() {
    _controllerTelephone.dispose();
    super.dispose();
  }

  void _confirmer() {
    final tel = _controllerTelephone.text.trim();
    final regex = RegExp(r'^(01|05|07)\d{8}$');
    if (!regex.hasMatch(tel)) {
      setState(() =>
          _erreur = 'Numéro invalide (format : 01/05/07 + 8 chiffres)');
      return;
    }

    setState(() {
      _erreur = null;
      _etape = _EtapePaiement.attente;
    });

    // Simulation d'attente de validation côté opérateur (USSD/PIN).
    Timer(const Duration(milliseconds: 2600), () async {
      if (!mounted) return;
      // Mise à jour optimiste du solde local (pas d'appel serveur ici :
      // c'est le backend qui créditera réellement une fois branché).
      final points = await AuthStorage.lirePoints();
      final token = await AuthStorage.lireToken();
      final userId = await AuthStorage.lireUserId();
      final prenom = await AuthStorage.lirePrenom();
      if (token != null && userId != null) {
        await AuthStorage.sauvegarderSession(
          token: token,
          userId: userId,
          prenom: prenom ?? '',
          points: points + widget.pack.pieces,
        );
      }
      if (!mounted) return;
      setState(() => _etape = _EtapePaiement.succes);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_etape != _EtapePaiement.succes)
              Row(
                children: [
                  GestureDetector(
                    onTap: _etape == _EtapePaiement.saisie
                        ? () => Navigator.maybePop(context)
                        : null,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(
                            _etape == _EtapePaiement.saisie ? 0.22 : 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white
                              .withOpacity(_etape == _EtapePaiement.saisie ? 1 : 0.4),
                          size: 16),
                    ),
                  ),
                ],
              ),
            Expanded(child: _buildContenu()),
          ],
        ),
      ),
    );
  }

  Widget _buildContenu() {
    switch (_etape) {
      case _EtapePaiement.saisie:
        return _buildSaisie();
      case _EtapePaiement.attente:
        return _buildAttente();
      case _EtapePaiement.succes:
        return _buildSucces();
    }
  }

  Widget _buildSaisie() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: widget.methode.couleur,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: widget.methode.couleur.withOpacity(0.4),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: Image.asset(
                widget.methode.imagePath,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(
                  child: Text(
                    widget.methode.sigle,
                    style: GoogleFonts.poppins(
                      color: widget.methode.couleurTexte,
                      fontWeight: FontWeight.w900,
                      fontSize: widget.methode.sigle.length > 3 ? 13 : 16,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text('Paiement ${widget.methode.nom}',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 20,
              )),
          const SizedBox(height: 6),
          Text(
            'Entrez le numéro ${widget.methode.nom} qui recevra la demande de paiement.',
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.85),
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 22),
          _buildRecap(),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              controller: _controllerTelephone,
              keyboardType: TextInputType.phone,
              style: GoogleFonts.poppins(
                color: DassbetColors.orangeDark,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: 'Ex : 0700000000',
                hintStyle: GoogleFonts.poppins(
                  color: DassbetColors.orangeDark.withOpacity(0.4),
                  fontWeight: FontWeight.w600,
                ),
                prefixIcon: Icon(Icons.phone_iphone_rounded,
                    color: DassbetColors.orangeDark.withOpacity(0.7)),
              ),
            ),
          ),
          if (_erreur != null) ...[
            const SizedBox(height: 10),
            DassbetErrorHint(text: _erreur!),
          ],
          const SizedBox(height: 26),
          DassbetButton(
            label: 'Confirmer • ${widget.pack.prixF} F',
            trailingIcon: Icons.lock_rounded,
            onTap: _confirmer,
          ),
        ],
      ),
    );
  }

  Widget _buildRecap() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.28)),
      ),
      child: Row(
        children: [
          const Icon(Icons.monetization_on_rounded,
              color: Colors.white, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text('${widget.pack.pieces} pièces',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                )),
          ),
          Text('${widget.pack.prixF} F',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 15,
              )),
        ],
      ),
    );
  }

  Widget _buildAttente() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 84,
            height: 84,
            child: Stack(
              alignment: Alignment.center,
              children: [
                const SizedBox(
                  width: 84,
                  height: 84,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 4),
                ),
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: widget.methode.couleur,
                    shape: BoxShape.circle,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(27),
                    child: Image.asset(
                      widget.methode.imagePath,
                      width: 54,
                      height: 54,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Center(
                        child: Text(
                          widget.methode.sigle,
                          style: GoogleFonts.poppins(
                            color: widget.methode.couleurTexte,
                            fontWeight: FontWeight.w900,
                            fontSize:
                                widget.methode.sigle.length > 3 ? 9.5 : 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          Text('En attente de confirmation…',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              )),
          const SizedBox(height: 10),
          Text(
            'Validez la transaction de ${widget.pack.prixF} F reçue sur le\n${_masquerNumero()} via ${widget.methode.nom}.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.85),
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSucces() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: const BoxDecoration(
              color: Color(0xFF36D86A),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded,
                color: Colors.white, size: 54),
          ),
          const SizedBox(height: 22),
          Text('Recharge réussie !',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 22,
              )),
          const SizedBox(height: 8),
          Text('+ ${widget.pack.pieces} pièces ajoutées à votre solde',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: Colors.white.withOpacity(0.9),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              )),
          const SizedBox(height: 34),
          SizedBox(
            width: 240,
            child: DassbetButton(
              label: 'Retour à l\u2019accueil',
              trailingIcon: Icons.home_rounded,
              onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ),
        ],
      ),
    );
  }

  String _masquerNumero() {
    final tel = _controllerTelephone.text.trim();
    if (tel.length < 10) return tel;
    return '${tel.substring(0, 4)}••••${tel.substring(8)}';
  }
}
