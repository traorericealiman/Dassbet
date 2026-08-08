import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_storage.dart';
import '../services/api_service.dart';
import '../widgets/fond.dart';
import '../widgets/dassbet_widgets.dart';

class MonCompteScreen extends StatefulWidget {
  const MonCompteScreen({super.key});

  @override
  State<MonCompteScreen> createState() => _MonCompteScreenState();
}

class _MonCompteScreenState extends State<MonCompteScreen> {
  final _prenomCtrl = TextEditingController();

  final _ancienCtrl = TextEditingController();
  final _nouveauCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _chargementProfil = true;
  bool _enregistrementPrenom = false;
  bool _enregistrementMdp = false;

  String? _erreurPrenom;
  String? _erreurMdp;
  String? _succesMdp;

  bool _voirAncien = false;
  bool _voirNouveau = false;
  bool _voirConfirm = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final prenom = await AuthStorage.lirePrenom();
    if (!mounted) return;
    setState(() {
      _prenomCtrl.text = prenom ?? '';
      _chargementProfil = false;
    });
  }

  @override
  void dispose() {
    _prenomCtrl.dispose();
    _ancienCtrl.dispose();
    _nouveauCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _enregistrerPrenom() async {
    final nouveauPrenom = _prenomCtrl.text.trim();
    setState(() => _erreurPrenom = null);

    if (nouveauPrenom.length < 2) {
      setState(() => _erreurPrenom =
          "Le nom d'utilisateur doit contenir au moins 2 caractères");
      return;
    }

    setState(() => _enregistrementPrenom = true);
    final result = await ApiService.modifierPrenom(nouveauPrenom);
    if (!mounted) return;
    setState(() => _enregistrementPrenom = false);

    if (result.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Nom d'utilisateur mis à jour"),
          backgroundColor: Color(0xFF36C45F),
        ),
      );
    } else {
      setState(() => _erreurPrenom = result.erreur);
    }
  }

  Future<void> _changerMotDePasse() async {
    setState(() {
      _erreurMdp = null;
      _succesMdp = null;
    });

    if (_ancienCtrl.text.isEmpty || _nouveauCtrl.text.isEmpty) {
      setState(() => _erreurMdp = 'Tous les champs sont requis');
      return;
    }
    if (_nouveauCtrl.text.length < 6) {
      setState(() => _erreurMdp =
          'Le nouveau mot de passe doit contenir au moins 6 caractères');
      return;
    }
    if (_nouveauCtrl.text != _confirmCtrl.text) {
      setState(() => _erreurMdp = 'La confirmation ne correspond pas');
      return;
    }

    setState(() => _enregistrementMdp = true);
    final result = await ApiService.changerMotDePasse(
      ancienMotDePasse: _ancienCtrl.text,
      nouveauMotDePasse: _nouveauCtrl.text,
    );
    if (!mounted) return;
    setState(() => _enregistrementMdp = false);

    if (result.ok) {
      _ancienCtrl.clear();
      _nouveauCtrl.clear();
      _confirmCtrl.clear();
      setState(() => _succesMdp = 'Mot de passe modifié avec succès');
    } else {
      setState(() => _erreurMdp = result.erreur);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Column(
        children: [
          const DassbetHeader(title: 'Mon compte'),
          Expanded(
            child: _chargementProfil
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.white))
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Card(
                          title: "Nom d'utilisateur",
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DassbetInput(
                                hint: "Votre nom d'utilisateur",
                                controller: _prenomCtrl,
                                prefixIcon: const Icon(
                                    Icons.person_outline_rounded,
                                    color: DassbetColors.orangeDark),
                              ),
                              if (_erreurPrenom != null) ...[
                                const SizedBox(height: 8),
                                _ErrorText(_erreurPrenom!),
                              ],
                              const SizedBox(height: 14),
                              _SaveButton(
                                label: 'Enregistrer',
                                loading: _enregistrementPrenom,
                                onTap: _enregistrerPrenom,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        _Card(
                          title: 'Mot de passe',
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DassbetInput(
                                hint: 'Ancien mot de passe',
                                controller: _ancienCtrl,
                                obscure: !_voirAncien,
                                prefixIcon: const Icon(Icons.lock_outline_rounded,
                                    color: DassbetColors.orangeDark),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _voirAncien
                                        ? Icons.visibility_off_rounded
                                        : Icons.visibility_rounded,
                                    color: DassbetColors.orangeDark,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      setState(() => _voirAncien = !_voirAncien),
                                ),
                              ),
                              const SizedBox(height: 12),
                              DassbetInput(
                                hint: 'Nouveau mot de passe',
                                controller: _nouveauCtrl,
                                obscure: !_voirNouveau,
                                prefixIcon: const Icon(Icons.lock_rounded,
                                    color: DassbetColors.orangeDark),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _voirNouveau
                                        ? Icons.visibility_off_rounded
                                        : Icons.visibility_rounded,
                                    color: DassbetColors.orangeDark,
                                    size: 20,
                                  ),
                                  onPressed: () => setState(
                                      () => _voirNouveau = !_voirNouveau),
                                ),
                              ),
                              const SizedBox(height: 12),
                              DassbetInput(
                                hint: 'Confirmer le nouveau mot de passe',
                                controller: _confirmCtrl,
                                obscure: !_voirConfirm,
                                prefixIcon: const Icon(
                                    Icons.lock_reset_rounded,
                                    color: DassbetColors.orangeDark),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _voirConfirm
                                        ? Icons.visibility_off_rounded
                                        : Icons.visibility_rounded,
                                    color: DassbetColors.orangeDark,
                                    size: 20,
                                  ),
                                  onPressed: () => setState(
                                      () => _voirConfirm = !_voirConfirm),
                                ),
                              ),
                              if (_erreurMdp != null) ...[
                                const SizedBox(height: 10),
                                _ErrorText(_erreurMdp!),
                              ],
                              if (_succesMdp != null) ...[
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    const Icon(Icons.check_circle_rounded,
                                        color: Color(0xFF36C45F), size: 16),
                                    const SizedBox(width: 6),
                                    Text(_succesMdp!,
                                        style: GoogleFonts.poppins(
                                            fontSize: 12.5,
                                            color: const Color(0xFF2A2A2A),
                                            fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 14),
                              _SaveButton(
                                label: 'Changer le mot de passe',
                                loading: _enregistrementMdp,
                                onTap: _changerMotDePasse,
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

// ── Petits composants réutilisés dans les écrans de paramètres ────────────

class _Card extends StatelessWidget {
  final String title;
  final Widget child;
  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
          Text(title,
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: const Color(0xFF2A2A2A))),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback onTap;
  const _SaveButton(
      {required this.label, required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        width: double.infinity,
        height: 48,
        decoration: BoxDecoration(
          color: DassbetColors.orangeDark,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.center,
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2.5),
              )
            : Text(label,
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14)),
      ),
    );
  }
}

class _ErrorText extends StatelessWidget {
  final String text;
  const _ErrorText(this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline_rounded,
            color: Color(0xFFD64545), size: 15),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  color: const Color(0xFFD64545),
                  fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}
