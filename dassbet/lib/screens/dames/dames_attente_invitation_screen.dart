import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/api_service.dart';
import '../../models/partie_dames.dart';
import '../../widgets/fond.dart';
import '../../widgets/dassbet_widgets.dart';
import 'dames_jeu_screen.dart';

/// Affiché côté INVITANT pendant qu'il attend que l'ami accepte ou refuse.
class DamesAttenteInvitationScreen extends StatefulWidget {
  final String partieId;
  final String adversaire;

  const DamesAttenteInvitationScreen({
    super.key,
    required this.partieId,
    required this.adversaire,
  });

  @override
  State<DamesAttenteInvitationScreen> createState() =>
      _DamesAttenteInvitationScreenState();
}

class _DamesAttenteInvitationScreenState
    extends State<DamesAttenteInvitationScreen> {
  Timer? _timer;
  String? _erreur;
  bool _annulationEnCours = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _verifier());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _verifier() async {
    final result = await ApiService.damesEtatPartie(widget.partieId);
    if (!mounted) return;

    if (!result.ok || result.data == null) {
      setState(() => _erreur = result.erreur);
      return;
    }

    final partie =
        PartieDames.fromJson(result.data!['partie'] as Map<String, dynamic>);

    if (partie.enCours) {
      _timer?.cancel();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              DamesJeuScreen(partieId: partie.id, partieInitiale: partie),
        ),
      );
    } else if (partie.statut == 'annulee') {
      _timer?.cancel();
      if (mounted) {
        setState(() => _erreur =
            '${widget.adversaire} a refusé l\u2019invitation. Votre mise a été remboursée.');
      }
    }
  }

  /// Annule l'invitation côté serveur (mise remboursée, disparaît chez
  /// l'invité) avant de quitter l'écran — sauf si elle a déjà été
  /// acceptée/refusée entre-temps, auquel cas l'annulation est simplement
  /// ignorée côté serveur.
  Future<void> _annulerEtQuitter() async {
    if (_annulationEnCours) return;
    setState(() => _annulationEnCours = true);
    _timer?.cancel();
    await ApiService.damesAnnulerInvitation(widget.partieId);
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_erreur == null) ...[
                const SizedBox(
                  width: 64,
                  height: 64,
                  child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 4,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'En attente de ${widget.adversaire}…',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Votre invitation a été envoyée. La partie démarrera dès qu\u2019elle sera acceptée.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(0.85),
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ] else ...[
                const Icon(Icons.info_outline_rounded,
                    color: Colors.white, size: 48),
                const SizedBox(height: 16),
                Text(_erreur!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    )),
              ],
              const SizedBox(height: 32),
              GestureDetector(
                onTap: _annulationEnCours
                    ? null
                    : (_erreur == null
                        ? _annulerEtQuitter
                        : () => Navigator.of(context).popUntil((r) => r.isFirst)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.20),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text('Retour à l\u2019accueil',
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
    );
  }
}
