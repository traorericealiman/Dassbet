import 'package:flutter/material.dart';

class GameItem {
  final String title;
  final String subtitle;
  final String imagePath; // chemin asset, ex: 'assets/games/dames.png'
  final IconData fallbackIcon;
  final List<Color> fallbackGradient;

  const GameItem({
    required this.title,
    required this.subtitle,
    required this.imagePath,
    required this.fallbackIcon,
    required this.fallbackGradient,
  });
}

/// Les 2 jeux disponibles.
const List<GameItem> kGames = [
  GameItem(
    title: 'DAMES',
    subtitle: 'Classique',
    imagePath: 'assets/images/dames.png',
    fallbackIcon: Icons.grid_4x4_rounded,
    fallbackGradient: [Color(0xFFE0A23B), Color(0xFF8B5A1E)],
  ),
  GameItem(
    title: 'LE GODÉ',
    subtitle: 'Multijoueur',
    imagePath: 'assets/images/gode.png',
    fallbackIcon: Icons.casino_rounded,
    fallbackGradient: [Color(0xFFE8E8E8), Color(0xFFB0B0B0)],
  ),
];