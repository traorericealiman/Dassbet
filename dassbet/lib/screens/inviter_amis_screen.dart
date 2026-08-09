import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config/app_links.dart';
import '../services/api_service.dart';
import '../widgets/fond.dart';
import '../widgets/dassbet_widgets.dart';

class InviterAmisScreen extends StatefulWidget {
  const InviterAmisScreen({super.key});

  @override
  State<InviterAmisScreen> createState() => _InviterAmisScreenState();
}

class _InviterAmisScreenState extends State<InviterAmisScreen> {
  bool _chargement = true;
  String? _erreur;
  String? _code;

  final _controllerCode = TextEditingController();
  bool _rejoindreEnCours = false;

  @override
  void initState() {
    super.initState();
    _chargerCode();
  }

  @override
  void dispose() {
    _controllerCode.dispose();
    super.dispose();
  }

  Future<void> _chargerCode() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });

    final result = await ApiService.profil();
    if (!mounted) return;

    if (result.ok && result.data != null) {
      setState(() {
        _code = result.data!['code_invitation'] as String?;
        _chargement = false;
      });
    } else {
      setState(() {
        _erreur = result.erreur ?? 'Impossible de charger votre lien.';
        _chargement = false;
      });
    }
  }

  void _copierLien() {
    if (_code == null) return;
    Clipboard.setData(ClipboardData(text: AppLinks.lienInvitation(_code!)));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Lien copié dans le presse-papiers !'),
        backgroundColor: const Color(0xFF36D86A),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _copierCode() {
    if (_code == null) return;
    Clipboard.setData(ClipboardData(text: _code!));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Code copié dans le presse-papiers !'),
        backgroundColor: const Color(0xFF36D86A),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _rejoindreAvecCode() async {
    final code = _controllerCode.text.trim();
    if (code.isEmpty) return;

    setState(() => _rejoindreEnCours = true);
    final result = await ApiService.rejoindreInvitation(code);
    if (!mounted) return;
    setState(() => _rejoindreEnCours = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.ok
            ? (result.data?['message'] as String? ?? 'Vous êtes maintenant amis !')
            : result.erreur ?? 'Code invalide.'),
        backgroundColor:
            result.ok ? const Color(0xFF36D86A) : const Color(0xFFE84C4C),
      ),
    );

    if (result.ok) {
      _controllerCode.clear();
      FocusScope.of(context).unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
            const SizedBox(height: 20),
            Text('INVITER DES AMIS',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 24,
                )),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildMonLien(),
                    const SizedBox(height: 32),
                    _buildRejoindre(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonLien() {
    if (_chargement) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    if (_erreur != null || _code == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DassbetErrorHint(text: _erreur ?? 'Lien indisponible.'),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _chargerCode,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.20),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('Réessayer',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  )),
            ),
          ),
        ],
      );
    }

    final lien = AppLinks.lienInvitation(_code!);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.link_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text('VOTRE LIEN D\u2019INVITATION', style: DS.label(size: 12)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Toute personne qui ouvre ce lien et se connecte devient automatiquement votre ami.',
          style: GoogleFonts.poppins(
            color: Colors.white.withOpacity(0.85),
            fontWeight: FontWeight.w500,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.16),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(
                lien,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _copierLien,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.copy_rounded,
                                color: DassbetColors.orangeDark, size: 16),
                            const SizedBox(width: 8),
                            Text('Copier le lien',
                                style: GoogleFonts.poppins(
                                  color: DassbetColors.orangeDark,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                )),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Text('Ou partagez ce code : ', style: DS.body(size: 12.5)),
            Text(_code!,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  letterSpacing: 1.2,
                )),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _copierCode,
              child: Icon(Icons.copy_rounded,
                  color: Colors.white.withOpacity(0.85), size: 16),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRejoindre() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('VOUS AVEZ REÇU UN CODE ?', style: DS.label(size: 12)),
        const SizedBox(height: 10),
        DassbetInput(
          hint: 'Entrez le code d\u2019invitation',
          controller: _controllerCode,
          prefixIcon: const Icon(Icons.qr_code_rounded,
              color: DassbetColors.orangeDark, size: 20),
        ),
        const SizedBox(height: 14),
        DassbetButton(
          label: _rejoindreEnCours ? 'Vérification...' : 'Devenir ami',
          enabled: !_rejoindreEnCours,
          trailingIcon: Icons.people_alt_rounded,
          onTap: _rejoindreAvecCode,
        ),
      ],
    );
  }
}
