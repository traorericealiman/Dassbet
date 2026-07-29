import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class NavItem {
  final IconData icon;
  final String label;
  final String? route; // route associée (null = pas encore implémentée)
  const NavItem({required this.icon, required this.label, this.route});
}

const List<NavItem> kNavItems = [
  NavItem(icon: Icons.home_rounded, label: 'ACCUEIL', route: '/home'),
  NavItem(icon: Icons.people_alt_rounded, label: 'AMIS'), // pas encore faite
  NavItem(icon: Icons.sports_esports_rounded, label: 'JEUX', route: '/games'),
  NavItem(icon: Icons.notifications_rounded, label: 'NOTIF.'), // pas encore faite
  NavItem(icon: Icons.tune_rounded, label: 'PARAM.'), // pas encore faite
];

class NavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap; // optionnel maintenant

  const NavBar({
    super.key,
    required this.currentIndex,
    this.onTap,
  });

  void _handleTap(BuildContext context, int i) {
    final item = kNavItems[i];

    // Si une fonction onTap personnalisée est fournie, on l'utilise en plus
    onTap?.call(i);

    // Si on est déjà sur cet onglet, ne rien faire
    if (i == currentIndex) return;

    if (item.route != null) {
      // Navigue vers la route en remplaçant l'écran actuel
      Navigator.pushReplacementNamed(context, item.route!);
    } else {
      // Page pas encore implémentée
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${item.label} : page en cours de construction'),
          duration: const Duration(seconds: 1),
          backgroundColor: const Color(0xFFFF6500),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFFC400),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(22),
          topRight: Radius.circular(22),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(kNavItems.length, (i) {
              final item = kNavItems[i];
              final selected = i == currentIndex;
              return Expanded(
                child: InkWell(
                  onTap: () => _handleTap(context, i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        item.icon,
                        size: 22,
                        color: selected
                            ? const Color(0xFFFF6500)
                            : Colors.white,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? const Color(0xFFFF6500)
                              : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}