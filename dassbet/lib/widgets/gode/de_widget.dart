import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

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

/// Dessine une face de dé (plate, sans profondeur). `valeur` = null affiche
/// un dé "caché" (point d'interrogation) — utilisé uniquement à l'état
/// initial, avant le tout premier lancer.
class DeWidget extends StatelessWidget {
  final int? valeur;
  final double taille;
  final Color pointColor;

  const DeWidget({
    super.key,
    required this.valeur,
    this.taille = 56,
    this.pointColor = const Color(0xFFB5142C),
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

// ============================================================
// ── Cube 3D ──────────────────────────────────────────────────
// Un vrai dé à 6 faces positionnées dans l'espace (comme un dé en
// CSS 3D), qui tourne réellement sur ses axes X/Y/Z. Les faces sont
// triées par profondeur à chaque frame pour que les faces visibles
// masquent bien celles de derrière (pas de "triche" par swap 2D).
//
// IMPORTANT (bug corrigé) : avec `setEntry(3, 2, p)` où p > 0 (notre
// cas), un point avec un z POSITIF s'éloigne de la caméra (paraît
// plus petit), et un z NÉGATIF s'en rapproche (paraît plus grand).
// La face "au repos" tournée vers le joueur doit donc avoir sa
// normale ramenée en (0, 0, -1), PAS (0, 0, 1). Les angles de repos
// ci-dessous sont calculés pour amener chaque normale locale vers
// (0, 0, -1) — c'est ce qui était inversé avant (chaque paire de
// faces opposées 1↔6, 3↔4, 2↔5 affichait l'inverse de la valeur
// demandée).
// ============================================================

/// Définition géométrique d'une face du cube : sa rotation locale
/// (pour la placer sur le bon côté du cube) et l'angle de groupe "au
/// repos" qui ramène cette face bien en face de la caméra.
class _FaceDef {
  final double localRx, localRy;
  final double restGx, restGy;
  final double nx, ny, nz; // normale locale (avant rotation du groupe)
  const _FaceDef(this.localRx, this.localRy, this.restGx, this.restGy,
      this.nx, this.ny, this.nz);
}

final Map<int, _FaceDef> _kFaces = {
  // valeur: (localRx, localRy, restGx,   restGy,  nx, ny, nz)
  1: _FaceDef(0, 0, 0, pi, 0, 0, 1),
  6: _FaceDef(0, pi, 0, 0, 0, 0, -1),
  3: _FaceDef(0, pi / 2, 0, pi / 2, 1, 0, 0),
  4: _FaceDef(0, -pi / 2, 0, -pi / 2, -1, 0, 0),
  2: _FaceDef(pi / 2, 0, pi / 2, 0, 0, -1, 0),
  5: _FaceDef(-pi / 2, 0, -pi / 2, 0, 0, 1, 0),
};

const double _kTwoPi = 2 * pi;

double _mod2pi(double a) {
  double r = a % _kTwoPi;
  if (r < 0) r += _kTwoPi;
  return r;
}

/// Une face physique du dé : fond ivoire avec léger biseau + points en relief.
class _FaceCube extends StatelessWidget {
  final int valeur;
  final double taille;
  final Color pointColor;
  final Color faceColor;

  const _FaceCube({
    required this.valeur,
    required this.taille,
    required this.pointColor,
    required this.faceColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color.lerp(faceColor, Colors.white, 0.55)!,
            faceColor,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(taille * 0.15),
        border: Border.all(color: Colors.white.withOpacity(0.9), width: taille * 0.025),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: taille * 0.06,
            offset: Offset(0, taille * 0.02),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(taille * 0.17),
        child: Stack(
          children: (_kPoints[valeur] ?? []).map((align) {
            return Align(
              alignment: align,
              child: Container(
                width: taille * 0.155,
                height: taille * 0.155,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Color.lerp(pointColor, Colors.black, 0.15)!,
                      pointColor,
                    ],
                    center: const Alignment(-0.3, -0.3),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.35),
                      blurRadius: 1.2,
                      offset: const Offset(0.4, 0.6),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

/// Le cube complet : 6 faces positionnées et triées par profondeur en
/// fonction de la rotation de groupe actuelle (gx, gy, gz en radians).
class _Cube3D extends StatelessWidget {
  final double taille;
  final double gx, gy, gz;
  final Color pointColor;
  final Color faceColor;

  const _Cube3D({
    required this.taille,
    required this.gx,
    required this.gy,
    required this.gz,
    required this.pointColor,
    required this.faceColor,
  });

  // Applique la même composition de rotation que la matrice de groupe
  // (rotateX ∘ rotateY ∘ rotateZ, donc rotZ appliqué en premier) à une
  // normale locale, pour connaître sa profondeur (z) actuelle.
  double _profondeur(double nx, double ny, double nz) {
    double x = nx, y = ny, z = nz;
    // rotZ
    final x1 = x * cos(gz) - y * sin(gz);
    final y1 = x * sin(gz) + y * cos(gz);
    x = x1;
    y = y1;
    // rotY
    final x2 = x * cos(gy) + z * sin(gy);
    final z2 = -x * sin(gy) + z * cos(gy);
    x = x2;
    z = z2;
    // rotX
    final y3 = y * cos(gx) - z * sin(gx);
    final z3 = y * sin(gx) + z * cos(gx);
    y = y3;
    z = z3;
    return z;
  }

  @override
  Widget build(BuildContext context) {
    final half = taille / 2;
    final groupBase = Matrix4.identity()
      ..setEntry(3, 2, 0.0026)
      ..rotateX(gx)
      ..rotateY(gy)
      ..rotateZ(gz);

    // Plus loin (z grand, positif) peint en premier ; plus proche
    // (z petit/négatif) peint en dernier, donc au-dessus.
    final ordre = _kFaces.entries.toList()
      ..sort((a, b) {
        final za = _profondeur(a.value.nx, a.value.ny, a.value.nz);
        final zb = _profondeur(b.value.nx, b.value.ny, b.value.nz);
        return zb.compareTo(za);
      });

    return SizedBox(
      width: taille,
      height: taille,
      child: Stack(
        clipBehavior: Clip.none,
        children: ordre.map((e) {
          final def = e.value;
          final faceLocal = Matrix4.identity()
            ..rotateX(def.localRx)
            ..rotateY(def.localRy)
            ..translate(0.0, 0.0, half);
          final m = groupBase.clone()..multiply(faceLocal);
          return Transform(
            transform: m,
            alignment: Alignment.center,
            child: _FaceCube(
              valeur: e.key,
              taille: taille,
              pointColor: pointColor,
              faceColor: faceColor,
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Un dé unique qui roule VRAIMENT en 3D : rotation continue sur ses
/// axes pendant le lancer (chaque face apparaît parce que le cube
/// tourne réellement, pas par un tirage aléatoire de face plate), puis
/// une phase d'atterrissage qui amène en douceur la bonne face vers la
/// caméra avec un petit rebond physique sur le plateau.
class DeAnimeWidget extends StatefulWidget {
  final bool lancer;
  final int? valeur; // valeur finale une fois stabilisé (null = pas encore connue)
  final double taille;
  final Color pointColor;
  final Color faceColor;

  /// Décalage (ms) avant que ce dé ne commence à rouler — permet de
  /// désynchroniser légèrement les deux dés d'une paire.
  final int delaiDemarrageMs;

  const DeAnimeWidget({
    super.key,
    required this.lancer,
    required this.valeur,
    this.taille = 62,
    this.pointColor = const Color(0xFFB5142C),
    this.faceColor = const Color(0xFFFDF7EC),
    this.delaiDemarrageMs = 0,
  });

  @override
  State<DeAnimeWidget> createState() => _DeAnimeWidgetState();
}

class _DeAnimeWidgetState extends State<DeAnimeWidget>
    with TickerProviderStateMixin {
  Ticker? _rollTicker;
  Duration? _rollStart;
  Timer? _timerDemarrage;

  late final AnimationController _landCtrl;
  late Animation<double> _landCurve;

  // Chute du dé au-dessus du plateau au moment où il est lancé (avant de
  // rouler) : il démarre en l'air, en plus petit (perspective), puis
  // "tombe" jusqu'au niveau du plateau.
  late final AnimationController _chuteCtrl;
  late Animation<double> _chuteCurve;

  final _rng = Random();

  bool _enRoulement = false;
  bool _aDejaLance = false;

  // Vitesses de rotation (tours/s) propres à cette instance, pour un
  // mouvement organique et non synchronisé entre les deux dés.
  late final double _vitX = 2.3 + _rng.nextDouble() * 1.1;
  late final double _vitY = 1.8 + _rng.nextDouble() * 1.0;
  late final double _vitZ = 0.5 + _rng.nextDouble() * 0.4;
  late final double _sensX = _rng.nextBool() ? 1 : -1;
  late final double _sensY = _rng.nextBool() ? 1 : -1;
  late final double _sensZ = _rng.nextBool() ? 1 : -1;

  // Angle de groupe courant (radians), persistant entre les phases pour
  // ne jamais "sauter" visuellement.
  double _gx = 0, _gy = 0, _gz = 0;

  // Interpolation d'atterrissage.
  double _startGx = 0, _startGy = 0, _startGz = 0;
  double _targetGx = 0, _targetGy = 0, _targetGz = 0;

  // Décollage vertical / écrasement pendant le rebond.
  double _levage = 0; // px, négatif = vers le haut
  double _echelleX = 1, _echelleY = 1;

  // Position/échelle pendant la chute (avant impact sur le plateau).
  double _chuteOffsetY = 0; // px, négatif = au-dessus du plateau
  double _chuteEchelle = 1;

  // Glissement latéral au moment où le dé "roule" jusqu'à l'arrêt.
  double _derapageX = 0; // px
  double _derapageDepart = 0;
  double _derapageCible = 0;

  @override
  void initState() {
    super.initState();
    _landCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _landCurve = CurvedAnimation(parent: _landCtrl, curve: Curves.easeOutCubic);
    _landCtrl.addListener(_onLandTick);

    _chuteCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _chuteCurve = CurvedAnimation(parent: _chuteCtrl, curve: Curves.easeInCubic);
    _chuteCtrl.addListener(_onChuteTick);

    if (widget.valeur != null && !widget.lancer) {
      // Dé déjà posé (ex: reprise d'écran) : on affiche directement la
      // bonne face, au repos.
      final def = _kFaces[widget.valeur!]!;
      _gx = def.restGx;
      _gy = def.restGy;
      _gz = 0;
      _aDejaLance = true;
    }

    if (widget.lancer) _programmerDemarrage();
  }

  @override
  void didUpdateWidget(covariant DeAnimeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lancer && !oldWidget.lancer) {
      _programmerDemarrage();
    } else if (!widget.lancer && oldWidget.lancer) {
      _demarrerAtterrissage();
    }
  }

  void _programmerDemarrage() {
    _timerDemarrage?.cancel();
    _timerDemarrage = Timer(Duration(milliseconds: widget.delaiDemarrageMs), () {
      if (!mounted) return;
      _demarrerRoulement();
    });
  }

  void _demarrerRoulement() {
    _landCtrl.stop();
    setState(() => _enRoulement = true);
    _rollStart = null;
    _rollTicker?.dispose();
    _rollTicker = createTicker(_onRollTick)..start();

    // Le dé démarre en l'air (petit, décalé vers le haut) et "tombe" sur
    // le plateau pendant qu'il tourne déjà — comme un vrai dé lancé.
    _chuteOffsetY = -130;
    _chuteEchelle = 0.55;
    _chuteCtrl
      ..value = 0
      ..forward();
  }

  void _onChuteTick() {
    final t = _chuteCurve.value;
    setState(() {
      _chuteOffsetY = -130 * (1 - t);
      _chuteEchelle = 0.55 + 0.45 * t;
    });
  }

  void _onRollTick(Duration elapsed) {
    _rollStart ??= elapsed;
    final t = (elapsed - _rollStart!).inMicroseconds / 1e6;
    // Angle déterministe en fonction du temps écoulé (pas d'accumulation
    // d'erreur, robuste aux variations de fréquence d'images).
    setState(() {
      _gx = _startGx + _sensX * t * _vitX * _kTwoPi;
      _gy = _startGy + _sensY * t * _vitY * _kTwoPi;
      _gz = _startGz + _sensZ * t * _vitZ * _kTwoPi;
      // Léger tressautement vertical façon "dé secoué dans le cornet".
      _levage = -sin(t * _kTwoPi * 5.2).abs() * 4.5;
      final pulse = sin(t * _kTwoPi * 5.2).abs() * 0.05;
      _echelleX = 1 - pulse * 0.5;
      _echelleY = 1 + pulse * 0.5;
      // Roulement latéral sur le plateau pendant que le dé tourne, avant
      // de se stabiliser au centre lors de l'atterrissage.
      _derapageX = sin(t * _kTwoPi * 1.7) * 10;
    });
  }

  void _demarrerAtterrissage() {
    _timerDemarrage?.cancel();
    _rollTicker?.stop();
    setState(() => _enRoulement = false);

    final valeur = widget.valeur ?? (1 + _rng.nextInt(6));
    final def = _kFaces[valeur]!;

    _startGx = _gx;
    _startGy = _gy;
    _startGz = _gz;

    // Ajoute 1 à 2 tours complets dans le sens où le dé tournait déjà,
    // pour un arrêt fluide et naturel (jamais de rotation "en arrière").
    final extraTours = 1 + _rng.nextInt(2);
    _targetGx = _prochainAngle(_startGx, def.restGx, extraTours);
    _targetGy = _prochainAngle(_startGy, def.restGy, extraTours);
    // Petite inclinaison résiduelle aléatoire (le dé ne retombe jamais
    // parfaitement droit), sans jamais changer la face visible.
    final tiltFinal = (_rng.nextDouble() - 0.5) * 0.16;
    _targetGz = _prochainAngle(_startGz, tiltFinal, extraTours);

    // Le dé finit de "rouler" sur le plateau et se stabilise au centre.
    _derapageDepart = _derapageX;
    _derapageCible = 0;

    _aDejaLance = true;
    _landCtrl
      ..value = 0
      ..forward();
  }

  double _prochainAngle(double current, double repos, int toursSupp) {
    final cible = _mod2pi(repos);
    final courantMod = _mod2pi(current);
    var diff = cible - courantMod;
    if (diff < 0) diff += _kTwoPi;
    return current + diff + toursSupp * _kTwoPi;
  }

  void _onLandTick() {
    final t = _landCurve.value; // 0..1, easeOutCubic (décélère franchement)
    setState(() {
      _gx = _startGx + (_targetGx - _startGx) * t;
      _gy = _startGy + (_targetGy - _startGy) * t;
      _gz = _startGz + (_targetGz - _startGz) * t;

      // Rebond physique : 2 petits bonds amortis avant l'immobilisation.
      final lin = _landCtrl.value;
      final rebond = sin(lin * pi * 2.4).abs() * (1 - lin) * 13;
      _levage = -rebond;

      // Écrasement à l'impact (quand le dé touche le plateau).
      final impact = (1 - (sin(lin * pi * 2.4).abs())) * (1 - lin);
      _echelleX = 1 + impact * 0.10;
      _echelleY = 1 - impact * 0.14;

      _derapageX = _derapageDepart + (_derapageCible - _derapageDepart) * t;

      if (lin >= 1) {
        _levage = 0;
        _echelleX = 1;
        _echelleY = 1;
        _derapageX = 0;
      }
    });
  }

  @override
  void dispose() {
    _timerDemarrage?.cancel();
    _rollTicker?.dispose();
    _landCtrl.dispose();
    _chuteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_aDejaLance && !_enRoulement) {
      // État initial, avant le tout premier lancer : simple placeholder.
      return DeWidget(valeur: null, taille: widget.taille, pointColor: widget.pointColor);
    }

    final hauteurTotale = _levage.abs() + _chuteOffsetY.abs();
    final ombreEchelle = (1 - (hauteurTotale / 90)).clamp(0.2, 1.0);
    final ombreOpacite = (0.32 * ombreEchelle).clamp(0.05, 0.32);

    return SizedBox(
      width: widget.taille * 1.35,
      height: widget.taille * 1.55,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          // Ombre au sol, qui rétrécit/s'éclaircit quand le dé "décolle",
          // et suit son glissement latéral sur le plateau.
          Positioned(
            bottom: widget.taille * 0.06,
            child: Transform.translate(
              offset: Offset(_derapageX, 0),
              child: Transform.scale(
                scaleX: ombreEchelle,
                scaleY: ombreEchelle * 0.45,
                child: Container(
                  width: widget.taille * 0.86,
                  height: widget.taille * 0.86,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.black.withOpacity(ombreOpacite),
                        Colors.black.withOpacity(0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Transform.translate(
            offset: Offset(_derapageX, _levage + _chuteOffsetY),
            child: Transform.scale(
              scale: _chuteEchelle,
              child: Transform.scale(
                scaleX: _echelleX,
                scaleY: _echelleY,
                child: _Cube3D(
                  taille: widget.taille,
                  gx: _gx,
                  gy: _gy,
                  gz: _gz,
                  pointColor: widget.pointColor,
                  faceColor: widget.faceColor,
                ),
              ),
            ),
          ),
        ],
      ),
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

    // Pas de largeur/hauteur fixée à la main : le Stack se dimensionne
    // lui-même sur son plus grand enfant (le Row en mainAxisSize.min),
    // donc aucun risque de mismatch/overflow entre la lueur et les dés.
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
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
    );
  }
}