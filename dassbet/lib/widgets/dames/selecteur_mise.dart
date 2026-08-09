import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../screens/recharge/recharge_screen.dart';
import '../dassbet_widgets.dart';

const List<int> kMisesRapides = [100, 250, 500, 1000, 2500];

class SelecteurMise extends StatelessWidget {
  final TextEditingController controller;
  final int pointsDisponibles;
  final VoidCallback? onRecharge;

  const SelecteurMise({
    super.key,
    required this.controller,
    required this.pointsDisponibles,
    this.onRecharge,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('VOTRE MISE', style: DS.label(size: 12)),
            const Spacer(),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RechargeScreen()),
                ).then((_) {
                  if (onRecharge != null) onRecharge!();
                });
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.35)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Solde : ${_format(pointsDisponibles)} F',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 20,
                      height: 20,
                      decoration: const BoxDecoration(
                        color: Color(0xFF36C45F),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.add_rounded,
                          color: Colors.white, size: 14),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        DassbetInput(
          hint: 'Montant à miser',
          keyboardType: TextInputType.number,
          controller: controller,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          prefixIcon: const Icon(Icons.emoji_events_rounded,
              color: DassbetColors.orangeDark, size: 20),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kMisesRapides.map((m) {
            final possible = m <= pointsDisponibles;
            return GestureDetector(
              onTap: possible
                  ? () => controller.text = m.toString()
                  : null,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(possible ? 0.20 : 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withOpacity(possible ? 0.4 : 0.15),
                  ),
                ),
                child: Text(
                  _format(m),
                  style: GoogleFonts.poppins(
                    color: Colors.white.withOpacity(possible ? 1 : 0.4),
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  static String _format(int v) {
    final s = v.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      if (i != 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}
