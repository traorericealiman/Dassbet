import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dassbet_widgets.dart';

/// Écran de résultat de fin de partie affiché en grand, plein écran :
/// fond teinté de la couleur du résultat, icône géante qui "rebondit" à
/// l'apparition, et une petite secousse pour la défaite. Partagé entre
/// tous les jeux (dames, godé…) pour un rendu identique partout.
class ResultatOverlay extends StatefulWidget {
  final IconData icone;
  final Color couleur;
  final String titre;
  final String message;
  final bool victoire;
  final bool afficherRejouer;
  final bool rejouerEnCours;
  final VoidCallback onRetour;
  final VoidCallback? onRejouer;

  const ResultatOverlay({
    super.key,
    required this.icone,
    required this.couleur,
    required this.titre,
    required this.message,
    required this.victoire,
    this.afficherRejouer = false,
    this.rejouerEnCours = false,
    required this.onRetour,
    this.onRejouer,
  });

  @override
  State<ResultatOverlay> createState() => _ResultatOverlayState();
}

class _ResultatOverlayState extends State<ResultatOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _echelleIcone;
  late final Animation<double> _fondu;
  late final Animation<Offset> _glisseTexte;

  double _secousseX = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _echelleIcone = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.22)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 65,
      ),
      TweenSequenceItem(tween: Tween(begin: 1.22, end: 1.0), weight: 35),
    ]).animate(_ctrl);
    _fondu = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _glisseTexte = Tween<Offset>(
      begin: const Offset(0, 0.22),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.3, 1.0, curve: Curves.easeOutCubic),
    ));
    _ctrl.forward();

    if (!widget.victoire) {
      Future.delayed(const Duration(milliseconds: 620), _secouer);
    }
  }

  Future<void> _secouer() async {
    for (final dx in [-16.0, 13.0, -10.0, 7.0, -4.0, 0.0]) {
      if (!mounted) return;
      setState(() => _secousseX = dx);
      await Future.delayed(const Duration(milliseconds: 45));
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        FadeTransition(
          opacity: _fondu,
          child: Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topCenter,
                radius: 1.4,
                colors: [
                  widget.couleur.withOpacity(0.6),
                  const Color(0xFF10121A),
                ],
              ),
            ),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              GestureDetector(
                onTap: widget.onRetour,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(20, 8, 0, 0),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded,
                        color: Colors.white, size: 16),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.translate(
                        offset: Offset(_secousseX, 0),
                        child: ScaleTransition(
                          scale: _echelleIcone,
                          child: Container(
                            width: 176,
                            height: 176,
                            decoration: BoxDecoration(
                              color: widget.couleur,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: widget.couleur.withOpacity(0.55),
                                  blurRadius: 64,
                                  spreadRadius: 8,
                                ),
                              ],
                            ),
                            child: Icon(widget.icone,
                                color: Colors.white, size: 96),
                          ),
                        ),
                      ),
                      const SizedBox(height: 34),
                      SlideTransition(
                        position: _glisseTexte,
                        child: FadeTransition(
                          opacity: _fondu,
                          child: Column(
                            children: [
                              Text(
                                widget.titre,
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 46,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 32),
                                child: Text(
                                  widget.message,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white.withOpacity(0.92),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 44),
                              if (widget.afficherRejouer &&
                                  widget.onRejouer != null) ...[
                                SizedBox(
                                  width: 240,
                                  child: DassbetButton(
                                    label: widget.rejouerEnCours
                                        ? 'Patientez...'
                                        : 'Rejouer',
                                    enabled: !widget.rejouerEnCours,
                                    trailingIcon: Icons.replay_rounded,
                                    onTap: widget.onRejouer,
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              GestureDetector(
                                onTap: widget.onRetour,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text('Retour aux jeux',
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
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
