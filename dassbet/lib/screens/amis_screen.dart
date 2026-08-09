import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_storage.dart';
import '../services/api_service.dart';
import '../models/ami.dart';
import '../widgets/fond.dart';
import '../widgets/navbar.dart';
import '../widgets/app_header.dart';
import '../widgets/dassbet_widgets.dart';
import 'inviter_amis_screen.dart';
import 'recharge/recharge_screen.dart';

class AmisScreen extends StatefulWidget {
  const AmisScreen({super.key});

  @override
  State<AmisScreen> createState() => _AmisScreenState();
}

class _AmisScreenState extends State<AmisScreen> {
  int _navIndex = 1;

  String _prenom = '';
  int _points = 0;

  bool _chargement = true;
  String? _erreur;
  List<Ami> _amis = [];

  @override
  void initState() {
    super.initState();
    _chargerUtilisateur();
    _chargerAmis();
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

  Future<void> _chargerAmis() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });

    final result = await ApiService.amis();

    if (!mounted) return;

    if (result.ok && result.data != null) {
      final liste = (result.data!['amis'] as List<dynamic>? ?? [])
          .map((j) => Ami.fromJson(j as Map<String, dynamic>))
          .toList();
      setState(() {
        _amis = liste;
        _chargement = false;
      });
    } else {
      setState(() {
        _erreur = result.erreur ?? 'Impossible de charger vos amis.';
        _chargement = false;
      });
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
              children: [
                const SizedBox(width: 38),
                Expanded(
                  child: Text(
                    'MES AMIS',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 21,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const InviterAmisScreen()),
                  ),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.20),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.person_add_alt_1_rounded,
                        color: Colors.white, size: 18),
                  ),
                ),
              ],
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
                onTap: _chargerAmis,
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

    if (_amis.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.people_outline_rounded,
                  color: Colors.white.withOpacity(0.85), size: 48),
              const SizedBox(height: 12),
              Text(
                'Vous n\u2019avez pas encore d\u2019amis',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Invitez vos proches pour jouer ensemble !',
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
      onRefresh: _chargerAmis,
      color: DassbetColors.orangeDark,
      child: ListView.separated(
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: _amis.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _AmiTile(ami: _amis[i]),
      ),
    );
  }
}

// ── Ligne d'un ami ────────────────────────────────────────────────

class _AmiTile extends StatefulWidget {
  final Ami ami;
  const _AmiTile({required this.ami});

  @override
  State<_AmiTile> createState() => _AmiTileState();
}

class _AmiTileState extends State<_AmiTile> {
  bool _envoiEnCours = false;

  Future<void> _inviter() async {
    if (_envoiEnCours) return;
    setState(() => _envoiEnCours = true);

    final result =
        await ApiService.inviterAmiJeu(widget.ami.amitieId);

    if (!mounted) return;
    setState(() => _envoiEnCours = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.ok
              ? 'Invitation envoyée à ${widget.ami.prenom} !'
              : result.erreur ?? 'Impossible d\u2019envoyer l\u2019invitation.',
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: result.ok
            ? const Color(0xFF36C45F)
            : const Color(0xFFE84C4C),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ami = widget.ami;
    final initiale =
        ami.prenom.isNotEmpty ? ami.prenom[0].toUpperCase() : '?';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.30), width: 1),
      ),
      child: Row(
        children: [
          // Avatar avec pastille "en ligne"
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFF3FA9E8), Color(0xFF1E6FD9)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  initiale,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              if (ami.enLigne)
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: const Color(0xFF36D86A),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),

          // Prénom + statut
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ami.prenom,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  ami.statutTexte,
                  style: GoogleFonts.poppins(
                    color: ami.enLigne
                        ? const Color(0xFFCFFFDD)
                        : Colors.white.withOpacity(0.75),
                    fontWeight: FontWeight.w500,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),

          // Bouton "Inviter à jouer"
          GestureDetector(
            onTap: _envoiEnCours ? null : _inviter,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(_envoiEnCours ? 0.6 : 1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: _envoiEnCours
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: DassbetColors.orangeDark,
                      ),
                    )
                  : Text(
                      'Inviter',
                      style: GoogleFonts.poppins(
                        color: DassbetColors.orangeDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
