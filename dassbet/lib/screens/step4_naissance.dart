import 'package:flutter/material.dart';
import '../widgets/fond.dart';
import '../widgets/dassbet_widgets.dart';
import 'step5_telephone.dart';

class Step4NaissanceScreen extends StatefulWidget {
  final String genre;
  final String prenom;
  const Step4NaissanceScreen({super.key, required this.genre, required this.prenom});

  @override
  State<Step4NaissanceScreen> createState() => _Step4NaissanceScreenState();
}

class _Step4NaissanceScreenState extends State<Step4NaissanceScreen> {
  final _ctrl = TextEditingController();

  bool get _valid => _ctrl.text.length == 10;

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Fond(
      child: Column(children: [
        DassbetAppBar(step: 4, showLoginShortcut: true),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: StepIndicator(current: 4, total: 6),
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(children: [
            Text('DATE DE\nNAISSANCE ?',
                textAlign: TextAlign.center,
                style: DS.display(size: 28)),
            const SizedBox(height: 6),
            Text('Format : JJ/MM/AAAA',
                style: DS.body(size: 13,
                    color: Colors.white.withOpacity(0.80),
                    weight: FontWeight.w400)),
            const SizedBox(height: 30),

            DassbetInput(
              hint: 'JJ/MM/AAAA',
              controller: _ctrl,
              keyboardType: TextInputType.number,
              prefixIcon: const Icon(Icons.calendar_month_rounded,
                  color: DassbetColors.orangeDark, size: 20),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 20),

            DassbetButton(
              label: 'Continuer',
              enabled: _valid,
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(
                      builder: (_) => Step5TelephoneScreen(
                          genre: widget.genre,
                          prenom: widget.prenom,
                          dateNaissance: _ctrl.text))),
            ),
          ]),
        ),
        const Spacer(),
      ]),
    );
  }
}
