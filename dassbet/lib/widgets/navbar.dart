import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class NavItem {
  final IconData icon;
  final String label;
  final String? route; // route associée (null = pas encore implémentée)
  const NavItem({required this.icon, required this.label, this.route});
}

const int kNotifNavIndex = 3;

const List<NavItem> kNavItems = [
  NavItem(icon: Icons.home_rounded, label: 'ACCUEIL', route: '/home'),
  NavItem(icon: Icons.people_alt_rounded, label: 'AMIS', route: '/amis'),
  NavItem(icon: Icons.sports_esports_rounded, label: 'JEUX', route: '/games'),
  NavItem(icon: Icons.notifications_rounded, label: 'NOTIF.', route: '/notifications'),
  NavItem(icon: Icons.tune_rounded, label: 'PARAM.', route: '/parametres'),
];

class NavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap; // optionnel maintenant

  const NavBar({
    super.key,
    required this.currentIndex,
    this.onTap,
  });

  @override
  State<NavBar> createState() => _NavBarState();
}

class _NavBarState extends State<NavBar> {
  int _nonLues = 0;

  @override
  void initState() {
    super.initState();
    _chargerCompteur();
  }

  Future<void> _chargerCompteur() async {
    // Requête légère, best-effort : on ignore silencieusement les erreurs
    // (pas de connexion, session invalide, etc.) pour ne jamais bloquer la navbar.
    final result = await ApiService.compteurNotifications();
    if (!mounted) return;
    if (result.ok && result.data != null) {
      setState(() {
        _nonLues = (result.data!['non_lues'] as num?)?.toInt() ?? 0;
      });
    }
  }

  void _handleTap(BuildContext context, int i) {
    final item = kNavItems[i];

    // Si une fonction onTap personnalisée est fournie, on l'utilise en plus
    widget.onTap?.call(i);

    // En ouvrant l'onglet notifications, on efface le badge localement
    if (i == kNotifNavIndex && _nonLues > 0) {
      setState(() => _nonLues = 0);
    }

    // Si on est déjà sur cet onglet, ne rien faire
    if (i == widget.currentIndex) return;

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
              final selected = i == widget.currentIndex;
              final showBadge = i == kNotifNavIndex && _nonLues > 0;
              return Expanded(
                child: InkWell(
                  onTap: () => _handleTap(context, i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            item.icon,
                            size: 22,
                            color: selected
                                ? const Color(0xFFFF6500)
                                : Colors.white,
                          ),
                          if (showBadge)
                            Positioned(
                              right: -6,
                              top: -4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 1),
                                constraints: const BoxConstraints(
                                    minWidth: 15, minHeight: 15),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE84C4C),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: const Color(0xFFFFC400),
                                      width: 1.5),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  _nonLues > 9 ? '9+' : '$_nonLues',
                                  style: GoogleFonts.poppins(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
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
