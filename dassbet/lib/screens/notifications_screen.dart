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
import 'gode/gode_jeu_screen.dart';
import 'recharge/recharge_screen.dart';

enum _FiltreNotif { toutes, nonLues, lues }

/// Titres posés par le backend sur une notification d'invitation à un
/// match encore en attente de réponse (par opposition aux notifications
/// de suivi "Invitation acceptée"/"Invitation refusée").
const _titresInvitationEnAttente = {'Invitation aux dames', 'Invitation au Godé'};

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
  _FiltreNotif _filtre = _FiltreNotif.toutes;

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
      // Dès qu'on entre dans l'écran, tout passe en "lu" — le badge sur
      // la navbar sert à prévenir AVANT l'ouverture, pas après.
      _toutMarquerLu();
    } else {
      setState(() {
        _erreur =
            result.erreur ?? 'Impossible de charger vos notifications.';
        _chargement = false;
      });
    }
  }

  int get _nonLues => _notifications.where((n) => !n.lue).length;

  List<NotificationDassbet> get _notificationsFiltrees {
    switch (_filtre) {
      case _FiltreNotif.nonLues:
        return _notifications.where((n) => !n.lue).toList();
      case _FiltreNotif.lues:
        return _notifications.where((n) => n.lue).toList();
      case _FiltreNotif.toutes:
        return _notifications;
    }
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
                partieGodeId: n.partieGodeId,
                lue: true,
                createdAt: n.createdAt,
              ))
          .toList();
    });

    await ApiService.marquerToutesLues();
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

  Future<void> _effacerTout() async {
    if (_notifications.isEmpty) return;

    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Effacer toutes les notifications ?'),
        content: const Text('Cette action est irréversible.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Effacer')),
        ],
      ),
    );
    if (confirme != true || !mounted) return;

    final ancienneListe = List<NotificationDassbet>.from(_notifications);
    setState(() => _notifications = []);

    for (final notif in ancienneListe) {
      await ApiService.supprimerNotification(notif.id);
    }
  }

  /// Accepte ou refuse une invitation à un match directement depuis sa
  /// notification. En cas de succès (ou d'invitation déjà périmée), on
  /// resynchronise la liste avec le serveur.
  Future<void> _repondreInvitation(
      NotificationDassbet notif, bool accepter) async {
    final estDames = notif.partieDamesId != null;
    final partieId =
        estDames ? notif.partieDamesId! : (notif.partieGodeId ?? '');
    if (partieId.isEmpty) return;

    final result = accepter
        ? (estDames
            ? await ApiService.damesAccepterInvitation(partieId)
            : await ApiService.godeAccepterInvitation(partieId))
        : (estDames
            ? await ApiService.damesRefuserInvitation(partieId)
            : await ApiService.godeRefuserInvitation(partieId));

    if (!mounted) return;

    if (result.ok) {
      if (accepter) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => estDames
                ? DamesJeuScreen(partieId: partieId)
                : GodeJeuScreen(partieId: partieId),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invitation refusée.'),
            backgroundColor: Color(0xFF36C45F),
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              result.erreur ?? 'Cette invitation n’est plus disponible.'),
          backgroundColor: const Color(0xFFE84C4C),
        ),
      );
    }

    // Que ça ait marché ou non, on resynchronise : la notification a été
    // traitée (ou n'était déjà plus valide) et doit disparaître.
    _chargerNotifications();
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
            padding: const EdgeInsets.fromLTRB(20, 30, 20, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'NOTIFICATIONS',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 21,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                if (!_chargement && _erreur == null && _notifications.isNotEmpty)
                  GestureDetector(
                    onTap: _effacerTout,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.20),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.delete_outline_rounded,
                              color: Colors.white, size: 15),
                          const SizedBox(width: 5),
                          Text('Effacer',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              )),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (!_chargement && _erreur == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF36D86A),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$_nonLues non lues',
                      style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.9),
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (!_chargement && _erreur == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
              child: _buildOnglets(),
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

  Widget _buildOnglets() {
    Widget onglet(_FiltreNotif f, String label, int count) {
      final actif = _filtre == f;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _filtre = f),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: actif ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    color: actif ? const Color(0xFFFF6500) : Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                if (count > 0) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: actif
                          ? const Color(0xFFFF6500)
                          : Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$count',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          onglet(_FiltreNotif.toutes, 'Toutes', _notifications.length),
          onglet(_FiltreNotif.nonLues, 'Non lues', _nonLues),
          onglet(_FiltreNotif.lues, 'Lues', _notifications.length - _nonLues),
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

    final liste = _notificationsFiltrees;

    if (liste.isEmpty) {
      final texte = _filtre == _FiltreNotif.nonLues
          ? 'Aucune notification non lue'
          : _filtre == _FiltreNotif.lues
              ? 'Aucune notification lue'
              : 'Aucune notification pour le moment';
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
                texte,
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
        itemCount: liste.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final notif = liste[i];
          final estInvitationEnAttente =
              _titresInvitationEnAttente.contains(notif.titre) &&
                  (notif.partieDamesId != null || notif.partieGodeId != null);
          // Une partie déjà gagnée/perdue est terminée : pas d'intérêt à
          // rouvrir l'écran de résultat, donc pas de clic possible.
          final estResultatFinal = notif.type == TypeNotification.gain ||
              notif.type == TypeNotification.perte;
          final clicable = !estInvitationEnAttente && !estResultatFinal;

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
              actionnable: estInvitationEnAttente,
              clicable: clicable,
              onAccepter: () => _repondreInvitation(notif, true),
              onRefuser: () => _repondreInvitation(notif, false),
              onTap: () {
                if (!clicable) return;
                if (notif.partieDamesId != null) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          DamesJeuScreen(partieId: notif.partieDamesId!),
                    ),
                  );
                } else if (notif.partieGodeId != null) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          GodeJeuScreen(partieId: notif.partieGodeId!),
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

class _NotificationTile extends StatefulWidget {
  final NotificationDassbet notif;
  final bool actionnable;
  final bool clicable;
  final VoidCallback onTap;
  final Future<void> Function() onAccepter;
  final Future<void> Function() onRefuser;

  const _NotificationTile({
    required this.notif,
    required this.actionnable,
    required this.clicable,
    required this.onTap,
    required this.onAccepter,
    required this.onRefuser,
  });

  @override
  State<_NotificationTile> createState() => _NotificationTileState();
}

class _NotificationTileState extends State<_NotificationTile> {
  bool _enCours = false;

  Future<void> _repondre(bool accepter) async {
    if (_enCours) return;
    setState(() => _enCours = true);
    if (accepter) {
      await widget.onAccepter();
    } else {
      await widget.onRefuser();
    }
    if (mounted) setState(() => _enCours = false);
  }

  @override
  Widget build(BuildContext context) {
    final notif = widget.notif;

    return GestureDetector(
      onTap: widget.clicable ? widget.onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: notif.couleur.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(notif.icone, color: notif.couleur, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (!notif.lue)
                        Container(
                          width: 7,
                          height: 7,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFF6500),
                            shape: BoxShape.circle,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          notif.titre,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF2A2A2A),
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        notif.texteRelatif,
                        style: GoogleFonts.poppins(
                          color: const Color(0xFF9A9A9A),
                          fontWeight: FontWeight.w500,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notif.message,
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF6A6A6A),
                      fontWeight: FontWeight.w400,
                      fontSize: 12.5,
                    ),
                  ),
                  if (widget.actionnable) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: _enCours ? null : () => _repondre(true),
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFF36C45F)
                                    .withOpacity(_enCours ? 0.6 : 1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: _enCours
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.check_rounded,
                                            color: Colors.white, size: 16),
                                        const SizedBox(width: 5),
                                        Text('Accepter',
                                            style: GoogleFonts.poppins(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12.5,
                                            )),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: _enCours ? null : () => _repondre(false),
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDEDED),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text('Refuser',
                                  style: GoogleFonts.poppins(
                                    color: const Color(0xFF6A6A6A),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  )),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
