import 'package:flutter/material.dart';

/// Un moyen de paiement mobile money proposé à l'étape suivante.
class MethodePaiement {
  final String id;
  final String nom;
  final String sigle; // texte court affiché en secours si l'image est indisponible
  final String imagePath;
  final Color couleur;
  final Color couleurTexte;

  const MethodePaiement({
    required this.id,
    required this.nom,
    required this.sigle,
    required this.imagePath,
    required this.couleur,
    this.couleurTexte = Colors.white,
  });
}

const List<MethodePaiement> kMethodesPaiement = [
  MethodePaiement(
    id: 'orange_money',
    nom: 'Orange Money',
    sigle: 'OM',
    imagePath: 'assets/images/orange.png',
    couleur: Color(0xFFFF6600),
  ),
  MethodePaiement(
    id: 'mtn_money',
    nom: 'MTN Money',
    sigle: 'MoMo',
    imagePath: 'assets/images/MTN.png',
    couleur: Color(0xFFFFCC00),
    couleurTexte: Color(0xFF1A1A1A),
  ),
  MethodePaiement(
    id: 'moov_money',
    nom: 'Moov Money',
    sigle: 'Moov',
    imagePath: 'assets/images/moov.jpg',
    couleur: Color(0xFF0072CE),
  ),
  MethodePaiement(
    id: 'wave',
    nom: 'Wave',
    sigle: 'Wave',
    imagePath: 'assets/images/wave.jpg',
    couleur: Color(0xFF1DC8E5),
  ),
];
