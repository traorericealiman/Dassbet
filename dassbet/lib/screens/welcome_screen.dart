import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/fond.dart';
import '../widgets/dassbet_widgets.dart';
import 'step1_genre.dart';
import 'login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Column(
        children: [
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
            ]),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(children: [
              Text('BIENVENUE SUR\nDASSBET',
                  textAlign: TextAlign.center,
                  style: DS.display(size: 32)),
              const SizedBox(height: 8),
              Text('Votre plateforme de paris sportifs',
                  style: DS.body(size: 14,
                      weight: FontWeight.w400,
                      color: Colors.white.withOpacity(0.85))),
              const SizedBox(height: 40),

              // Create account
              _WelcomeTile(
                label: 'CRÉER UN COMPTE',
                icon: Icons.person_add_alt_1_rounded,
                white: true,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const Step1GenreScreen())),
              ),
              const SizedBox(height: 14),

              // Login
              _WelcomeTile(
                label: 'SE CONNECTER',
                icon: Icons.login_rounded,
                white: false,
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const LoginScreen())),
              ),
              const SizedBox(height: 18),

              BonusBanner(text: 'Nouveau ? Recevez 5 000 PTS de bonus de bienvenue !'),
            ]),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _WelcomeTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool white;
  final VoidCallback onTap;

  const _WelcomeTile({
    required this.label,
    required this.icon,
    required this.white,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 17),
        decoration: BoxDecoration(
          color: white ? Colors.white : Colors.white.withOpacity(0.18),
          borderRadius: BorderRadius.circular(14),
          border: white
              ? null
              : Border.all(color: Colors.white.withOpacity(0.45), width: 1.5),
          boxShadow: white
              ? [BoxShadow(color: Colors.black.withOpacity(0.10),
                  blurRadius: 14, offset: const Offset(0, 5))]
              : [],
        ),
        child: Row(children: [
          Icon(icon,
              color: white ? DassbetColors.orangeDark : Colors.white,
              size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Text(label,
                style: GoogleFonts.poppins(
                  color: white ? DassbetColors.orangeDark : Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  letterSpacing: 0.6,
                )),
          ),
          Icon(Icons.chevron_right_rounded,
              color: white
                  ? DassbetColors.orangeDark
                  : Colors.white.withOpacity(0.8),
              size: 22),
        ]),
      ),
    );
  }
}
