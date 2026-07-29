import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/fond.dart';
import '../widgets/dassbet_widgets.dart';
import '../services/api_service.dart';
import 'step1_genre.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _showPass   = false;
  bool _chargement = false;
  String? _erreur;

  bool get _canLogin =>
      _phoneCtrl.text.trim().length >= 10 && _passCtrl.text.length >= 6;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  // ── Appel API ────────────────────────────────────────────────

  Future<void> _seConnecter() async {
    if (!_canLogin || _chargement) return;

    setState(() {
      _chargement = true;
      _erreur = null;
    });

    final result = await ApiService.connexion(
      telephone: _phoneCtrl.text.trim(),
      motDePasse: _passCtrl.text,
    );

    if (!mounted) return;

    if (result.ok) {
      // ✅ Succès — naviguer vers l'écran principal
      Navigator.pushNamedAndRemoveUntil(context, '/home', (r) => false);
      return;
    } else {
      setState(() => _erreur = result.erreur);
    }

    setState(() => _chargement = false);
  }

  // ── UI ───────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(children: [
            Text('DASSBET',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                  letterSpacing: 1.5,
                )),
            const Spacer(),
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
          ]),
        ),

        const Spacer(),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Text('BON RETOUR !', style: DS.display(size: 30))),
            const SizedBox(height: 6),
            Center(
              child: Text('Connectez-vous à votre compte',
                  style: DS.body(
                      size: 14,
                      color: Colors.white.withOpacity(0.85),
                      weight: FontWeight.w400)),
            ),
            const SizedBox(height: 36),

            DassbetInput(
              label: 'Numéro de téléphone',
              hint: '0712345678',
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              prefixIcon: const Icon(Icons.phone_rounded,
                  color: DassbetColors.orangeDark, size: 20),
              onChanged: (_) => setState(() => _erreur = null),
            ),
            const SizedBox(height: 16),

            DassbetInput(
              label: 'Mot de passe',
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

            // Message d'erreur API
            if (_erreur != null) ...[
              const SizedBox(height: 10),
              DassbetErrorHint(text: _erreur!),
            ],

            const SizedBox(height: 28),

            // Bouton avec état de chargement
            _chargement
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.white))
                : DassbetButton(
                    label: 'Se connecter',
                    enabled: _canLogin,
                    trailingIcon: Icons.login_rounded,
                    onTap: _seConnecter,
                  ),

            const SizedBox(height: 20),

            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text("Pas encore de compte ?  ",
                  style: DS.body(
                      size: 13,
                      color: Colors.white.withOpacity(0.85),
                      weight: FontWeight.w400)),
              GestureDetector(
                onTap: () => Navigator.pushReplacement(context,
                    MaterialPageRoute(
                        builder: (_) => const Step1GenreScreen())),
                child: Text('Créer un compte',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                      decorationColor: Colors.white,
                    )),
              ),
            ]),
          ]),
        ),

        const Spacer(),
      ]),
    );
  }
}
