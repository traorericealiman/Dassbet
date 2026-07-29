import 'package:flutter/material.dart';
import '../widgets/fond.dart';
import '../widgets/dassbet_widgets.dart';
import 'step6_motdepasse.dart';

class Step5TelephoneScreen extends StatefulWidget {
  final String genre;
  final String prenom;
  final String dateNaissance;
  const Step5TelephoneScreen({
    super.key,
    required this.genre,
    required this.prenom,
    required this.dateNaissance,
  });

  @override
  State<Step5TelephoneScreen> createState() => _Step5TelephoneScreenState();
}

class _Step5TelephoneScreenState extends State<Step5TelephoneScreen> {
  final _ctrl = TextEditingController();

  bool get _valid => _ctrl.text.trim().length >= 10;

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Column(children: [
        DassbetAppBar(step: 5, showLoginShortcut: true),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: StepIndicator(current: 5, total: 6),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(children: [
            Text('VOTRE NUMÉRO ?', style: DS.display(size: 28)),
            const SizedBox(height: 6),
            Text('Format : 01/05/07 + 8 chiffres',
                style: DS.body(size: 13,
                    color: Colors.white.withOpacity(0.80),
                    weight: FontWeight.w400)),
            const SizedBox(height: 30),

            DassbetInput(
              hint: '0712345678',
              controller: _ctrl,
              keyboardType: TextInputType.phone,
              prefixIcon: const Icon(Icons.phone_rounded,
                  color: DassbetColors.orangeDark, size: 20),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 20),

            DassbetButton(
              label: 'Continuer',
              enabled: _valid,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(
                      builder: (_) => Step6MotDePasseScreen(
                          genre: widget.genre,
                          prenom: widget.prenom,
                          dateNaissance: widget.dateNaissance,
                          telephone: _ctrl.text.trim()))),
            ),
          ]),
        ),
        const Spacer(),
      ]),
    );
  }
}
