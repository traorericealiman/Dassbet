import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/fond.dart';
import '../widgets/dassbet_widgets.dart';

/// Écran des conditions d'utilisation / règlement de la plateforme.
///
/// ⚠️ Le texte ci-dessous est un modèle générique à adapter : faites-le
/// relire par un juriste avant publication (surtout les sections sur les
/// points, les litiges et l'âge minimum), en particulier si des points
/// peuvent un jour être convertis en argent réel.
class ConditionsScreen extends StatelessWidget {
  const ConditionsScreen({super.key});

  static const _sections = [
    (
      titre: '1. Objet',
      texte:
          "Les présentes conditions régissent l'utilisation de l'application "
          "Dassbet, qui propose des jeux entre utilisateurs (dames, etc.) "
          "avec mise de points virtuels. En créant un compte, vous acceptez "
          "ces conditions dans leur intégralité.",
    ),
    (
      titre: '2. Âge minimum',
      texte:
          "L'inscription est réservée aux personnes majeures selon la "
          "législation en vigueur dans leur pays de résidence. Dassbet se "
          "réserve le droit de demander une preuve d'âge et de suspendre "
          "tout compte ne respectant pas cette condition.",
    ),
    (
      titre: '3. Compte utilisateur',
      texte:
          "Chaque utilisateur est responsable de la confidentialité de son "
          "mot de passe et de toute activité effectuée depuis son compte. "
          "Un compte est strictement personnel et ne peut pas être partagé, "
          "cédé ou vendu.",
    ),
    (
      titre: '4. Points et mises',
      texte:
          "Les points utilisés dans l'application sont des unités "
          "virtuelles internes à Dassbet. Ils n'ont pas de valeur monétaire "
          "et ne peuvent être ni achetés, ni revendus, ni échangés contre "
          "de l'argent réel, sauf mention contraire explicitement prévue "
          "par l'application. Une mise engagée dans une partie est "
          "débitée du solde ; le gagnant reçoit la mise de son adversaire.",
    ),
    (
      titre: '5. Parties entre joueurs',
      texte:
          "Chaque partie (contre un ami, un adversaire aléatoire ou un "
          "robot) se déroule selon les règles standard du jeu concerné. "
          "En cas de partie nulle, les mises sont remboursées. Dassbet se "
          "réserve le droit d'annuler une partie en cas de suspicion de "
          "fraude, de triche ou de dysfonctionnement technique avéré.",
    ),
    (
      titre: '6. Comportement interdit',
      texte:
          "Sont interdits : l'usage de robots ou de logiciels tiers pour "
          "jouer automatiquement, la création de plusieurs comptes par une "
          "même personne dans le but de s'avantager, le harcèlement ou les "
          "propos injurieux envers d'autres joueurs, et toute tentative "
          "d'exploitation d'une faille du système. Tout manquement peut "
          "entraîner la suspension ou la suppression du compte.",
    ),
    (
      titre: '7. Amis et notifications',
      texte:
          "Les fonctionnalités sociales (demandes d'amis, invitations à "
          "jouer, notifications) sont fournies pour améliorer votre "
          "expérience. Vous pouvez refuser une demande ou bloquer un "
          "utilisateur à tout moment.",
    ),
    (
      titre: '8. Suspension et suppression de compte',
      texte:
          "Dassbet peut suspendre ou supprimer un compte en cas de "
          "violation des présentes conditions. Vous pouvez également "
          "demander la suppression définitive de votre compte à tout "
          "moment via la section Aide & support.",
    ),
    (
      titre: '9. Modification des conditions',
      texte:
          "Ces conditions peuvent être mises à jour. En cas de changement "
          "important, vous en serez informé dans l'application. La "
          "poursuite de l'utilisation de Dassbet après modification vaut "
          "acceptation des nouvelles conditions.",
    ),
    (
      titre: '10. Contact',
      texte:
          "Pour toute question relative à ces conditions, contactez le "
          "support depuis la section Aide & support de l'application.",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Column(
        children: [
          const DassbetHeader(title: "Conditions d'utilisation"),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Règlement de la plateforme',
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: const Color(0xFF2A2A2A))),
                        const SizedBox(height: 4),
                        Text('Dernière mise à jour : à compléter',
                            style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                color: const Color(0xFF9A9A9A))),
                        const SizedBox(height: 18),
                        for (final s in _sections) ...[
                          Text(s.titre,
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: DassbetColors.orangeDark)),
                          const SizedBox(height: 6),
                          Text(s.texte,
                              style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  height: 1.55,
                                  color: const Color(0xFF555555))),
                          const SizedBox(height: 18),
                        ],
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
