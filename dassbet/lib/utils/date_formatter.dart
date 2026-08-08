import 'package:flutter/services.dart';

/// Formateur qui insère automatiquement les "/" pendant la saisie
/// d'une date au format JJ/MM/AAAA (ex: taper "15041995" affiche
/// "15/04/1995").
class DateNaissanceFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final isDeleting = newValue.text.length < oldValue.text.length;

    // On ne garde que les chiffres
    var digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    // Permet au backspace de "manger" le "/" auto-inséré en un seul
    // appui, plutôt que de rester bloqué dessus.
    if (isDeleting && (digits.length == 2 || digits.length == 4)) {
      digits = digits.substring(0, digits.length - 1);
    }

    // Maximum 8 chiffres : JJMMAAAA
    if (digits.length > 8) {
      digits = digits.substring(0, 8);
    }

    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      if (i == 1 || i == 3) buffer.write('/');
    }

    final texte = buffer.toString();
    return TextEditingValue(
      text: texte,
      selection: TextSelection.collapsed(offset: texte.length),
    );
  }
}
