import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/fond.dart';
import '../widgets/dassbet_widgets.dart';
import '../services/api_service.dart';
// import 'home_screen.dart'; // ← décommentez quand la home existe

class Step6MotDePasseScreen extends StatefulWidget {
  final String genre;
  final String prenom;
  final String dateNaissance;
  final String telephone;

  const Step6MotDePasseScreen({
    super.key,
    required this.genre,
    required this.prenom,
    required this.dateNaissance,
    required this.telephone,
  });

  @override
  State<Step6MotDePasseScreen> createState() => _Step6MotDePasseScreenState();
}

class _Step6MotDePasseScreenState extends State<Step6MotDePasseScreen> {
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _showPass     = false;
  bool _showConfirm  = false;
  bool _chargement   = false;
  String? _erreur;

  bool get _passValid  => _passCtrl.text.length >= 6;
  bool get _match      => _passCtrl.text == _confirmCtrl.text && _confirmCtrl.text.isNotEmpty;
  bool get _canSubmit  => _passValid && _match && !_chargement;

  String? get _confirmError {
    if (_confirmCtrl.text.isEmpty) return null;
    if (_passCtrl.text != _confirmCtrl.text) return 'Les mots de passe ne correspondent pas';
    return null;
  }

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // ── Appel API ────────────────────────────────────────────────

  Future<void> _sInscrire() async {
    if (!_canSubmit) return;

    setState(() {
      _chargement = true;
      _erreur = null;
    });

    final result = await ApiService.inscription(
      prenom: widget.prenom,
      genre: widget.genre,
      dateNaissance: widget.dateNaissance,
      telephone: widget.telephone,
      motDePasse: _passCtrl.text,
    );

    if (!mounted) return;

    if (result.ok) {
      // ✅ Succès — naviguer vers l'écran principal
      // Navigator.pushAndRemoveUntil(
      //   context,
      //   MaterialPageRoute(builder: (_) => const HomeScreen()),
      //   (_) => false, // vide le stack de navigation (plus de retour possible)
      // );

      // Temporaire : snackbar jusqu'à ce que la home soit créée
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Compte créé ! Bienvenue ${widget.prenom}',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
          backgroundColor: const Color(0xFFE07000),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } else {
      setState(() => _erreur = result.erreur);
    }

    setState(() => _chargement = false);
  }

  // ── UI ───────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: SingleChildScrollView(
        child: Column(children: [
          DassbetAppBar(step: 6, showLoginShortcut: true),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: StepIndicator(current: 6, total: 6),
          ),
          const SizedBox(height: 60),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(children: [
              Text('MOT DE PASSE', style: DS.display(size: 28)),
              const SizedBox(height: 6),
              Text('Minimum 6 caractères',
                  style: DS.body(
                      size: 13,
                      color: Colors.white.withOpacity(0.80),
                      weight: FontWeight.w400)),
              const SizedBox(height: 32),

              // Mot de passe
              DassbetInput(
                hint: '••••••••',
                controller: _passCtrl,
                obscure: !_showPass,
                prefixIcon: const Icon(Icons.lock_rounded,
                    color: DassbetColors.orangeDark, size: 20),
                suffixIcon: IconButton(
                  icon: Icon(
                    _showPass
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: DassbetColors.orangeDark.withOpacity(0.55), size: 20,
                  ),
                  onPressed: () => setState(() => _showPass = !_showPass),
                ),
                onChanged: (_) => setState(() => _erreur = null),
              ),
              const SizedBox(height: 14),

              // Confirmation
              DassbetInput(
                hint: 'Confirmer le mot de passe',
                controller: _confirmCtrl,
                obscure: !_showConfirm,
                prefixIcon: const Icon(Icons.lock_outline_rounded,
                    color: DassbetColors.orangeDark, size: 20),
                suffixIcon: IconButton(
                  icon: Icon(
                    _showConfirm
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: DassbetColors.orangeDark.withOpacity(0.55), size: 20,
                  ),
                  onPressed: () => setState(() => _showConfirm = !_showConfirm),
                ),
                onChanged: (_) => setState(() {}),
              ),

              // Erreur de confirmation de mot de passe
              if (_confirmError != null) ...[
                const SizedBox(height: 8),
                DassbetErrorHint(text: _confirmError!),
              ],

              // Erreur API
              if (_erreur != null) ...[
                const SizedBox(height: 8),
                DassbetErrorHint(text: _erreur!),
              ],

              const SizedBox(height: 20),
              BonusBanner(text: 'Bonus de bienvenue : 5 000 PTS offerts !'),
              const SizedBox(height: 24),

              // Bouton soumettre
              _chargement
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.white))
                  : GestureDetector(
                      onTap: _canSubmit ? _sInscrire : null,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: double.infinity,
                        height: 54,
                        decoration: BoxDecoration(
                          color: _canSubmit
                              ? Colors.white
                              : Colors.white.withOpacity(0.40),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: _canSubmit
                              ? [
                                  BoxShadow(
                                      color: Colors.black.withOpacity(0.12),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6))
                                ]
                              : [],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Commencer l'aventure",
                              style: DS.button(
                                color: _canSubmit
                                    ? DassbetColors.orangeDark
                                    : DassbetColors.orangeDark.withOpacity(0.40),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              const SizedBox(height: 40),
            ]),
          ),
        ]),
      ),
    );
  }
}
