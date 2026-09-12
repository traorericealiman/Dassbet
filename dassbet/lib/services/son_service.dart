import 'package:audioplayers/audioplayers.dart';

/// Centralise les effets sonores du jeu (dés qui roulent, résultat…).
/// Un seul lecteur en boucle pour le roulement, et un lecteur jetable
/// par effet ponctuel pour ne jamais couper un son en cours.
class SonService {
  SonService._();
  static final SonService instance = SonService._();

  final AudioPlayer _roulement = AudioPlayer();
  bool _actif = true;

  bool get sonActif => _actif;

  void activerSon(bool actif) {
    _actif = actif;
    if (!actif) arreterRoulement();
  }

  Future<void> demarrerRoulement() async {
    if (!_actif) return;
    try {
      await _roulement.stop();
      await _roulement.setReleaseMode(ReleaseMode.loop);
      await _roulement.setVolume(0.9);
      await _roulement.play(AssetSource('sounds/gode/des_roulement.wav'));
    } catch (_) {
      // Le son ne doit jamais bloquer le jeu s'il échoue à se charger.
    }
  }

  Future<void> arreterRoulement() async {
    try {
      await _roulement.stop();
    } catch (_) {}
  }

  Future<void> _jouerEffet(String fichier, {double volume = 1.0}) async {
    if (!_actif) return;
    try {
      final lecteur = AudioPlayer();
      await lecteur.setReleaseMode(ReleaseMode.release);
      await lecteur.setVolume(volume);
      await lecteur.play(AssetSource('sounds/gode/$fichier'));
      lecteur.onPlayerComplete.listen((_) => lecteur.dispose());
    } catch (_) {}
  }

  Future<void> jouerPose() => _jouerEffet('des_pose.wav');
  Future<void> jouerVictoire() => _jouerEffet('victoire.wav');
  Future<void> jouerDefaite() => _jouerEffet('defaite.wav');
  Future<void> jouerEgalite() => _jouerEffet('egalite.wav', volume: 0.8);

  void dispose() {
    _roulement.dispose();
  }
}
