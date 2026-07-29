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

/// Les 4 jeux disponibles pour le moment.
const List<GameItem> kGames = [
  GameItem(
    title: 'DAMES',
    subtitle: 'Classique',
    imagePath: 'assets/games/dames.png',
    fallbackIcon: Icons.grid_4x4_rounded,
    fallbackGradient: [Color(0xFFE0A23B), Color(0xFF8B5A1E)],
  ),
  GameItem(
    title: 'LUDO',
    subtitle: 'Multijoueur',
    imagePath: 'assets/games/ludo.png',
    fallbackIcon: Icons.casino_rounded,
    fallbackGradient: [Color(0xFF3FA9E8), Color(0xFF1E6FD9)],
  ),
  GameItem(
    title: 'LE GODÉ',
    subtitle: 'Multijoueur',
    imagePath: 'assets/games/gode.png',
    fallbackIcon: Icons.casino_rounded,
    fallbackGradient: [Color(0xFFE8E8E8), Color(0xFFB0B0B0)],
  ),
  GameItem(
    title: 'CARTES',
    subtitle: 'Belote & +',
    imagePath: 'assets/games/cartes.png',
    fallbackIcon: Icons.style_rounded,
    fallbackGradient: [Color(0xFFE0473B), Color(0xFFB0271E)],
  ),
];