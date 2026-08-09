import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_storage.dart';
import '../services/api_service.dart';
import '../models/notification_dassbet.dart';
import '../widgets/fond.dart';
import '../widgets/navbar.dart';
import '../widgets/app_header.dart';
import '../widgets/dassbet_widgets.dart';
import 'dames/dames_jeu_screen.dart';
import 'recharge/recharge_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  int _navIndex = 3;

  String _prenom = '';
  int _points = 0;

  bool _chargement = true;
  String? _erreur;
  List<NotificationDassbet> _notifications = [];

  @override
  void initState() {
    super.initState();
    _chargerUtilisateur();
    _chargerNotifications();
  }

  Future<void> _chargerUtilisateur() async {
    final prenom = await AuthStorage.lirePrenom();
    final points = await AuthStorage.lirePoints();

    if (!mounted) return;
    setState(() {
      _prenom = prenom ?? '';
      _points = points;
    });
  }

  Future<void> _chargerNotifications() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });

    final result = await ApiService.notifications();

    if (!mounted) return;

    if (result.ok && result.data != null) {
      final liste = (result.data!['notifications'] as List<dynamic>? ?? [])
          .map((j) =>
              NotificationDassbet.fromJson(j as Map<String, dynamic>))
          .toList();
      setState(() {
        _notifications = liste;
        _chargement = false;
      });
    } else {
      setState(() {
        _erreur =
            result.erreur ?? 'Impossible de charger vos notifications.';
        _chargement = false;
      });
    }
  }

  int get _nonLues => _notifications.where((n) => !n.lue).length;

  Future<void> _marquerLue(NotificationDassbet notif) async {
    if (notif.lue) return;

    // Mise à jour optimiste
    setState(() {
      final i = _notifications.indexWhere((n) => n.id == notif.id);
      if (i != -1) {
        _notifications[i] = NotificationDassbet(
          id: notif.id,
          type: notif.type,
          titre: notif.titre,
          message: notif.message,
          amitieId: notif.amitieId,
          partieDamesId: notif.partieDamesId,
          lue: true,
          createdAt: notif.createdAt,
        );
      }
    });

    await ApiService.marquerNotificationLue(notif.id);
  }

  Future<void> _toutMarquerLu() async {
    if (_nonLues == 0) return;

    setState(() {
      _notifications = _notifications
          .map((n) => NotificationDassbet(
                id: n.id,
                type: n.type,
                titre: n.titre,
                message: n.message,
                amitieId: n.amitieId,
                partieDamesId: n.partieDamesId,
                lue: true,
                createdAt: n.createdAt,
              ))
          .toList();
    });

    final result = await ApiService.marquerToutesLues();
    if (!mounted) return;

    if (!result.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.erreur ?? 'Une erreur est survenue.'),
          backgroundColor: const Color(0xFFE84C4C),
        ),
      );
    }
  }

  Future<void> _supprimer(NotificationDassbet notif) async {
    final ancienneListe = List<NotificationDassbet>.from(_notifications);
    setState(() {
      _notifications.removeWhere((n) => n.id == notif.id);
    });

    final result = await ApiService.supprimerNotification(notif.id);
    if (!mounted) return;

    if (!result.ok) {
      // On restaure la liste si la suppression a échoué côté serveur
      setState(() => _notifications = ancienneListe);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.erreur ?? 'Suppression impossible.'),
          backgroundColor: const Color(0xFFE84C4C),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Column(
        children: [
          AppHeader(
            prenom: _prenom,
            points: _points,
            onAddTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RechargeScreen()),
              ).then((_) => _chargerUtilisateur());
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 30, 20, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'NOTIFICATIONS',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 21,
                    letterSpacing: 0.4,
                  ),
                ),
                if (_nonLues > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE84C4C),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$_nonLues',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!_chargement && _erreur == null && _nonLues > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: _toutMarquerLu,
                  child: Text(
                    'Tout marquer comme lu',
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                      decoration: TextDecoration.underline,
                      decorationColor: Colors.white.withOpacity(0.6),
                    ),
                  ),
                ),
              ),
            ),
          Expanded(child: _buildBody()),
          NavBar(
            currentIndex: _navIndex,
            onTap: (i) => setState(() => _navIndex = i),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_chargement) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    if (_erreur != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DassbetErrorHint(text: _erreur!),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _chargerNotifications,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 10),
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
          ),
        ),
      );
    }

    if (_notifications.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.notifications_none_rounded,
                  color: Colors.white.withOpacity(0.85), size: 48),
              const SizedBox(height: 12),
              Text(
                'Aucune notification pour le moment',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Vos amis, matchs et gains apparaîtront ici.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white.withOpacity(0.8),
                  fontWeight: FontWeight.w400,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _chargerNotifications,
      color: DassbetColors.orangeDark,
      child: ListView.separated(
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: _notifications.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final notif = _notifications[i];
          return Dismissible(
            key: ValueKey(notif.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              decoration: BoxDecoration(
                color: const Color(0xFFE84C4C).withOpacity(0.85),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.delete_outline_rounded,
                  color: Colors.white),
            ),
            onDismissed: (_) => _supprimer(notif),
            child: _NotificationTile(
              notif: notif,
              onTap: () {
                _marquerLue(notif);
                if (notif.partieDamesId != null) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          DamesJeuScreen(partieId: notif.partieDamesId!),
                    ),
                  );
                }
              },
            ),
          );
        },
      ),
    );
  }
}

// ── Ligne d'une notification ────────────────────────────────────

class _NotificationTile extends StatelessWidget {
  final NotificationDassbet notif;
  final VoidCallback onTap;

  const _NotificationTile({required this.notif, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: notif.lue
              ? Colors.white.withOpacity(0.10)
              : Colors.white.withOpacity(0.22),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: notif.lue
                ? Colors.white.withOpacity(0.18)
                : Colors.white.withOpacity(0.40),
            width: 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: notif.couleur.withOpacity(0.85),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(notif.icone, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notif.titre,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      if (!notif.lue)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFC400),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    notif.message,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.85),
                      fontWeight: FontWeight.w400,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    notif.texteRelatif,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.60),
                      fontWeight: FontWeight.w500,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
