import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/fond.dart';
import '../widgets/dassbet_widgets.dart';

class AideSupportScreen extends StatelessWidget {
  const AideSupportScreen({super.key});

  static const _faq = [
    (
      q: 'Comment fonctionnent les points ?',
      r: 'Chaque compte démarre avec un solde de points. Vous misez des '
          "points sur vos parties (dames, etc.) : vous en gagnez si vous "
          "gagnez la partie, vous en perdez si vous la perdez. Le solde "
          "s'affiche en haut de l'écran et se met à jour après chaque partie.",
    ),
    (
      q: 'Comment jouer contre un ami ?',
      r: "Depuis l'onglet Amis, ouvrez le profil de votre ami puis "
          '"Inviter à jouer". Il recevra une notification pour accepter ou '
          'refuser la partie et la mise proposée.',
    ),
    (
      q: 'Comment jouer contre un adversaire aléatoire ?',
      r: "Choisissez un jeu, sélectionnez votre mise puis \"Adversaire "
          'aléatoire". Vous êtes automatiquement mis en relation avec un '
          'autre joueur disponible pour la même mise.',
    ),
    (
      q: "Que se passe-t-il en cas de partie nulle ?",
      r: 'En cas de partie nulle (par exemple 25 coups sans prise aux '
          'dames), les mises sont remboursées aux deux joueurs.',
    ),
    (
      q: "J'ai un problème avec mon solde de points",
      r: 'Vérifiez d\'abord votre connexion et actualisez l\'écran '
          "d'accueil. Si le problème persiste, contactez le support "
          'ci-dessous avec la date et l\'heure de la partie concernée.',
    ),
    (
      q: 'Comment changer mon nom d\'utilisateur ou mon mot de passe ?',
      r: 'Rendez-vous dans Paramètres → Mon compte. Vous pouvez y modifier '
          "votre nom d'utilisateur et votre mot de passe à tout moment.",
    ),
    (
      q: 'Comment désactiver le son dans les jeux ?',
      r: "Rendez-vous dans Paramètres et désactivez l'interrupteur "
          '"Son des jeux". Le réglage est mémorisé sur votre appareil.',
    ),
    (
      q: 'Comment supprimer mon compte ?',
      r: 'Contactez le support via les coordonnées ci-dessous en précisant '
          'votre numéro de téléphone associé au compte. La suppression est '
          'définitive et irréversible.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Column(
        children: [
          const DassbetHeader(title: 'Aide & support'),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('QUESTIONS FRÉQUENTES',
                      style: DS.label(size: 11)),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        dividerColor: Colors.transparent,
                      ),
                      child: Column(
                        children: [
                          for (int i = 0; i < _faq.length; i++) ...[
                            if (i != 0)
                              const Divider(height: 1, indent: 16, endIndent: 16),
                            ExpansionTile(
                              tilePadding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              childrenPadding: const EdgeInsets.fromLTRB(
                                  16, 0, 16, 16),
                              iconColor: DassbetColors.orangeDark,
                              collapsedIconColor: DassbetColors.orangeDark,
                              title: Text(_faq[i].q,
                                  style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      color: const Color(0xFF2A2A2A))),
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(_faq[i].r,
                                      style: GoogleFonts.poppins(
                                          fontSize: 13,
                                          height: 1.5,
                                          color: const Color(0xFF6B6B6B))),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  Text('BESOIN D\'AIDE ?', style: DS.label(size: 11)),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white.withOpacity(0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Notre équipe support reste disponible si vous "
                          'n\'avez pas trouvé de réponse ci-dessus.',
                          style: DS.body(size: 13),
                        ),
                        const SizedBox(height: 14),
                        const _ContactRow(
                          icon: Icons.mail_outline_rounded,
                          label: 'support@dassbet.com',
                        ),
                        const SizedBox(height: 10),
                        const _ContactRow(
                          icon: Icons.chat_bubble_outline_rounded,
                          label: 'WhatsApp : +225 XX XX XX XX XX',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String label;
  const _ContactRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.white, size: 17),
        const SizedBox(width: 10),
        Text(label,
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    );
  }
}
