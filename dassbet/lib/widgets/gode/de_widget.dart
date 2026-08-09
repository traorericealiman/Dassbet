import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

/// Positions des points (0.0-1.0) pour chaque face d'un dé (1 à 6).
const Map<int, List<Alignment>> _kPoints = {
  1: [Alignment.center],
  2: [Alignment.topLeft, Alignment.bottomRight],
  3: [Alignment.topLeft, Alignment.center, Alignment.bottomRight],
  4: [Alignment.topLeft, Alignment.topRight, Alignment.bottomLeft, Alignment.bottomRight],
  5: [
    Alignment.topLeft, Alignment.topRight, Alignment.center,
    Alignment.bottomLeft, Alignment.bottomRight,
  ],
  6: [
    Alignment.topLeft, Alignment.topRight,
    Alignment.centerLeft, Alignment.centerRight,
    Alignment.bottomLeft, Alignment.bottomRight,
  ],
};

/// Dessine une face de dé. `valeur` = null affiche un dé "caché" (point d'interrogation).
class DeWidget extends StatelessWidget {
  final int? valeur;
  final double taille;
  final Color pointColor;

  const DeWidget({
    super.key,
    required this.valeur,
    this.taille = 56,
    this.pointColor = const Color(0xFFE06200),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.white, Color(0xFFF1F1F1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(taille * 0.22),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.28),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: valeur == null
          ? Center(
              child: Text('?',
                  style: TextStyle(
                    fontSize: taille * 0.5,
                    fontWeight: FontWeight.w800,
                    color: pointColor.withOpacity(0.4),
                  )),
            )
          : Padding(
              padding: EdgeInsets.all(taille * 0.16),
              child: Stack(
                children: (_kPoints[valeur] ?? []).map((align) {
                  return Align(
                    alignment: align,
                    child: Container(
                      width: taille * 0.16,
                      height: taille * 0.16,
                      decoration: BoxDecoration(
                        color: pointColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
    );
  }
}

/// Une paire de dés côte à côte (affichage statique, sans animation).
class PaireDesWidget extends StatelessWidget {
  final List<int>? des; // null = pas encore lancé
  final double taille;

  const PaireDesWidget({super.key, required this.des, this.taille = 56});

  @override
  Widget build(BuildContext context) {
    final d1 = des != null && des!.isNotEmpty ? des![0] : null;
    final d2 = des != null && des!.length > 1 ? des![1] : null;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DeWidget(valeur: d1, taille: taille),
        SizedBox(width: taille * 0.2),
        DeWidget(valeur: d2, taille: taille),
      ],
    );
  }
}

/// Un dé unique qui "roule" en 3D (tumbling autour de 2 axes + secousses),
/// puis retombe avec un rebond marqué sur [valeur] dès que [lancer]
/// repasse à faux. Pensé pour durer un moment (~1.6s) et être bien visible.
class DeAnimeWidget extends StatefulWidget {
  final bool lancer;
  final int? valeur; // valeur finale une fois stabilisé (null = caché/'?')
  final double taille;
  final Color pointColor;

  /// Décalage (ms) avant que ce dé ne commence à rouler — permet de
  /// désynchroniser légèrement les deux dés d'une paire.
  final int delaiDemarrageMs;

  const DeAnimeWidget({
    super.key,
    required this.lancer,
    required this.valeur,
    this.taille = 62,
    this.pointColor = const Color(0xFFE06200),
    this.delaiDemarrageMs = 0,
  });

  @override
  State<DeAnimeWidget> createState() => _DeAnimeWidgetState();
}

class _DeAnimeWidgetState extends State<DeAnimeWidget>
    with TickerProviderStateMixin {
  // Contrôleur continu pendant le roulement (tumbling ininterrompu).
  late final AnimationController _rotationCtrl;
  // Contrôleur ponctuel pour le rebond d'atterrissage.
  late final AnimationController _atterrissageCtrl;
  late final Animation<double> _atterrissage;

  Timer? _timerFace;
  Timer? _timerDemarrage;
  int _faceAffichee = 1;
  final _rng = Random();
  bool _enRoulement = false;

  @override
  void initState() {
    super.initState();
    _rotationCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _atterrissageCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _atterrissage = CurvedAnimation(
      parent: _atterrissageCtrl,
      curve: Curves.elasticOut,
    );

    _faceAffichee = widget.valeur ?? (1 + _rng.nextInt(6));
    if (widget.lancer) _demarrer();
  }

  @override
  void didUpdateWidget(covariant DeAnimeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lancer && !oldWidget.lancer) {
      _demarrer();
    } else if (!widget.lancer && oldWidget.lancer) {
      _arreter();
    }
  }

  void _demarrer() {
    _timerDemarrage?.cancel();
    _timerDemarrage = Timer(Duration(milliseconds: widget.delaiDemarrageMs), () {
      if (!mounted) return;
      setState(() => _enRoulement = true);
      _rotationCtrl
        ..value = 0
        ..repeat();

      // Les faces défilent plus vite au début puis ralentissent un peu,
      // comme un vrai dé qui perd de l'énergie avant de se stabiliser.
      _programmerProchaineFace(rapide: true);
    });
  }

  void _programmerProchaineFace({required bool rapide}) {
    _timerFace?.cancel();
    if (!_enRoulement || !mounted) return;
    final delai = rapide ? 70 : 110;
    _timerFace = Timer(Duration(milliseconds: delai), () {
      if (!mounted || !_enRoulement) return;
      setState(() => _faceAffichee = 1 + _rng.nextInt(6));
      _programmerProchaineFace(rapide: rapide);
    });
  }

  void _arreter() {
    _timerDemarrage?.cancel();
    _timerFace?.cancel();
    _rotationCtrl.stop();
    setState(() {
      _enRoulement = false;
      if (widget.valeur != null) _faceAffichee = widget.valeur!;
    });
    _atterrissageCtrl
      ..value = 0
      ..forward();
  }

  @override
  void dispose() {
    _timerDemarrage?.cancel();
    _timerFace?.cancel();
    _rotationCtrl.dispose();
    _atterrissageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_rotationCtrl, _atterrissageCtrl]),
      builder: (context, child) {
        final valeurAffichee = _enRoulement ? _faceAffichee : widget.valeur;
        final rt = _rotationCtrl.value; // 0..1 en boucle pendant le roulement

        double angleX = 0, angleY = 0, angleZ = 0;
        double echelle = 1.0;
        double decalageY = 0;
        double decalageX = 0;

        if (_enRoulement) {
          // Tumbling continu sur 2 axes + léger tangage + petites secousses
          // latérales façon "dé qui rebondit dans le cornet".
          angleX = sin(rt * 2 * pi * 3) * 0.9;
          angleY = cos(rt * 2 * pi * 2.3) * 0.9;
          angleZ = sin(rt * 2 * pi * 1.4) * 0.25;
          decalageY = -((sin(rt * 2 * pi * 4).abs()) * 10);
          decalageX = sin(rt * 2 * pi * 5) * 5;
          echelle = 0.92 + sin(rt * 2 * pi * 4).abs() * 0.10;
        } else {
          // Rebond d'atterrissage : dépassement puis stabilisation (elasticOut).
          final at = _atterrissage.value;
          echelle = 0.55 + at * 0.45;
          angleZ = (1 - _atterrissageCtrl.value) * 0.18 *
              (widget.delaiDemarrageMs.isEven ? 1 : -1);
        }

        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0018)
          ..rotateX(angleX)
          ..rotateY(angleY)
          ..rotateZ(angleZ)
          ..scale(echelle.clamp(0.5, 1.25));

        return Transform.translate(
          offset: Offset(decalageX, decalageY),
          child: Transform(
            alignment: Alignment.center,
            transform: matrix,
            child: DeWidget(
              valeur: valeurAffichee,
              taille: widget.taille,
              pointColor: widget.pointColor,
            ),
          ),
        );
      },
    );
  }
}

/// Une paire de dés animés, avec une lueur d'impact qui pulse brièvement
/// au moment où ils se stabilisent (feedback "juteux" à l'atterrissage).
class PaireDesAnimeeWidget extends StatefulWidget {
  final bool lancer;
  final List<int>? des; // valeurs finales une fois stabilisé
  final double taille;

  const PaireDesAnimeeWidget({
    super.key,
    required this.lancer,
    required this.des,
    this.taille = 62,
  });

  @override
  State<PaireDesAnimeeWidget> createState() => _PaireDesAnimeeWidgetState();
}

class _PaireDesAnimeeWidgetState extends State<PaireDesAnimeeWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _lueurCtrl;

  @override
  void initState() {
    super.initState();
    _lueurCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void didUpdateWidget(covariant PaireDesAnimeeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.lancer && oldWidget.lancer) {
      // Les dés viennent de se stabiliser : petit flash lumineux.
      _lueurCtrl
        ..value = 0
        ..forward();
    }
  }

  @override
  void dispose() {
    _lueurCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d1 = widget.des != null && widget.des!.isNotEmpty ? widget.des![0] : null;
    final d2 = widget.des != null && widget.des!.length > 1 ? widget.des![1] : null;

    return SizedBox(
      width: widget.taille * 2.6,
      height: widget.taille * 1.5,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _lueurCtrl,
            builder: (context, _) {
              final v = _lueurCtrl.value;
              final opacite = (1 - v).clamp(0.0, 1.0) * 0.55;
              final echelle = 0.7 + v * 0.9;
              if (opacite <= 0) return const SizedBox.shrink();
              return Transform.scale(
                scale: echelle,
                child: Container(
                  width: widget.taille * 2.2,
                  height: widget.taille * 1.3,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.amberAccent.withOpacity(opacite),
                        Colors.amberAccent.withOpacity(0),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DeAnimeWidget(lancer: widget.lancer, valeur: d1, taille: widget.taille),
              SizedBox(width: widget.taille * 0.25),
              DeAnimeWidget(
                lancer: widget.lancer,
                valeur: d2,
                taille: widget.taille,
                delaiDemarrageMs: 90,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
