import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_storage.dart';
import '../services/api_service.dart';
import '../widgets/fond.dart';
import '../widgets/dassbet_widgets.dart';
import 'login_screen.dart';
import 'welcome_screen.dart';
import 'amis_screen.dart';

/// Écran ouvert quand quelqu'un clique sur un lien du type
/// https://dassbet.com/#/invite/ABC1234
class InvitationRecueScreen extends StatefulWidget {
  final String code;

  const InvitationRecueScreen({super.key, required this.code});

  @override
  State<InvitationRecueScreen> createState() => _InvitationRecueScreenState();
}

class _InvitationRecueScreenState extends State<InvitationRecueScreen> {
  bool _chargement = true;
  String? _erreur;
  String? _prenomInviteur;
  bool _connecte = false;
  bool _actionEnCours = false;
  bool _succes = false;
  String? _messageSucces;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });

    final connecte = await AuthStorage.estConnecte();
    final result = await ApiService.voirInvitation(widget.code);

    if (!mounted) return;

    if (result.ok && result.data != null) {
      setState(() {
        _prenomInviteur = result.data!['prenom'] as String?;
        _connecte = connecte;
        _chargement = false;
      });
    } else {
      setState(() {
        _erreur = result.erreur ?? 'Ce lien d\u2019invitation n\u2019est plus valide.';
        _chargement = false;
      });
    }
  }

  Future<void> _accepter() async {
    setState(() => _actionEnCours = true);
    final result = await ApiService.rejoindreInvitation(widget.code);
    if (!mounted) return;

    if (result.ok) {
      setState(() {
        _actionEnCours = false;
        _succes = true;
        _messageSucces =
            result.data?['message'] as String? ?? 'Vous êtes maintenant amis !';
      });
    } else {
      setState(() => _actionEnCours = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.erreur ?? 'Impossible d\u2019accepter cette invitation.'),
          backgroundColor: const Color(0xFFE84C4C),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Center(
          child: _chargement
              ? const CircularProgressIndicator(color: Colors.white)
              : _erreur != null
                  ? _buildErreur()
                  : _succes
                      ? _buildSucces()
                      : _buildInvitation(),
        ),
      ),
    );
  }

  Widget _buildErreur() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.link_off_rounded, color: Colors.white, size: 52),
        const SizedBox(height: 18),
        Text(_erreur!,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            )),
        const SizedBox(height: 24),
        SizedBox(
          width: 220,
          child: DassbetButton(
            label: 'Aller à l\u2019accueil',
            onTap: () => Navigator.of(context).pushNamedAndRemoveUntil(
                '/home', (r) => false),
          ),
        ),
      ],
    );
  }

  Widget _buildSucces() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: const BoxDecoration(
            color: Color(0xFF36D86A),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 42),
        ),
        const SizedBox(height: 22),
        Text(_messageSucces ?? 'Vous êtes maintenant amis !',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 17,
            )),
        const SizedBox(height: 26),
        SizedBox(
          width: 220,
          child: DassbetButton(
            label: 'Voir mes amis',
            trailingIcon: Icons.people_alt_rounded,
            onTap: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const AmisScreen()),
              (r) => false,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInvitation() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.20),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.people_alt_rounded, color: Colors.white, size: 40),
        ),
        const SizedBox(height: 22),
        Text('${_prenomInviteur ?? 'Quelqu\u2019un'} vous invite sur Dassbet !',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 19,
            )),
        const SizedBox(height: 8),
        Text(
          _connecte
              ? 'Acceptez pour devenir ami instantanément.'
              : 'Connectez-vous ou créez un compte pour devenir ami.',
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            color: Colors.white.withOpacity(0.85),
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 30),
        if (_connecte) ...[
          SizedBox(
            width: 240,
            child: DassbetButton(
              label: _actionEnCours ? 'Patientez...' : 'Devenir ami',
              enabled: !_actionEnCours,
              trailingIcon: Icons.check_rounded,
              onTap: _accepter,
            ),
          ),
        ] else ...[
          SizedBox(
            width: 240,
            child: DassbetButton(
              label: 'Se connecter',
              trailingIcon: Icons.login_rounded,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const WelcomeScreen()),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text('Créer un compte',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  )),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Une fois connecté(e), rouvrez ce même lien pour finaliser l\u2019amitié.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: Colors.white.withOpacity(0.7),
              fontWeight: FontWeight.w400,
              fontSize: 11.5,
            ),
          ),
        ],
      ],
    );
  }
}
