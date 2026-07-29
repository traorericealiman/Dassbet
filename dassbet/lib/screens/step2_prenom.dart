import 'package:flutter/material.dart';
import '../widgets/fond.dart';
import '../widgets/dassbet_widgets.dart';
import 'step4_naissance.dart';

class Step2PrenomScreen extends StatefulWidget {
  final String genre;
  const Step2PrenomScreen({super.key, required this.genre});

  @override
  State<Step2PrenomScreen> createState() => _Step2PrenomScreenState();
}

class _Step2PrenomScreenState extends State<Step2PrenomScreen> {
  final _ctrl = TextEditingController();

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Column(children: [
        DassbetAppBar(step: 2, showLoginShortcut: true),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: StepIndicator(current: 2, total: 6),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(children: [
            Text('VOTRE PRÉNOM ?', style: DS.display(size: 28)),
            const SizedBox(height: 32),

            DassbetInput(
              hint: 'Votre prénom',
              controller: _ctrl,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 20),

            DassbetButton(
              label: 'Continuer',
              enabled: _ctrl.text.trim().isNotEmpty,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(
                      builder: (_) => Step4NaissanceScreen(
                          genre: widget.genre,
                          prenom: _ctrl.text.trim()))),
            ),
          ]),
        ),
        const Spacer(),
      ]),
    );
  }
}
