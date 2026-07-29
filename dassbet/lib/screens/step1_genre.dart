import 'package:flutter/material.dart';
import '../widgets/fond.dart';
import '../widgets/dassbet_widgets.dart';
import 'step2_prenom.dart';

class Step1GenreScreen extends StatefulWidget {
  const Step1GenreScreen({super.key});

  @override
  State<Step1GenreScreen> createState() => _Step1GenreScreenState();
}

class _Step1GenreScreenState extends State<Step1GenreScreen> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Column(children: [
        DassbetAppBar(step: 1, showLoginShortcut: true),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: StepIndicator(current: 1, total: 6),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(children: [
            Text('BIENVENUE !', style: DS.display(size: 30)),
            const SizedBox(height: 6),
            Text('Vous êtes ?',
                style: DS.body(size: 15,
                    color: Colors.white.withOpacity(0.85),
                    weight: FontWeight.w400)),
            const SizedBox(height: 32),

            DassbetChoiceTile(
              label: 'HOMME',
              icon: Icons.man_rounded,
              selected: _selected == 'homme',
              onTap: () => setState(() => _selected = 'homme'),
            ),
            const SizedBox(height: 12),
            DassbetChoiceTile(
              label: 'FEMME',
              icon: Icons.woman_rounded,
              selected: _selected == 'femme',
              onTap: () => setState(() => _selected = 'femme'),
            ),
            const SizedBox(height: 12),
            DassbetChoiceTile(
              label: 'AUTRE',
              icon: Icons.people_alt_rounded,
              selected: _selected == 'autre',
              onTap: () => setState(() => _selected = 'autre'),
            ),
            const SizedBox(height: 28),

            DassbetButton(
              label: 'Continuer',
              enabled: _selected != null,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(
                      builder: (_) => Step2PrenomScreen(genre: _selected!))),
            ),
          ]),
        ),
        const Spacer(),
      ]),
    );
  }
}
