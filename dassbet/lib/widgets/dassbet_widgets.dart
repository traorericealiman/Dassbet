import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// ── Color palette ────────────────────────────────────────────────────────────

class DassbetColors {
  static const orange      = Color(0xFFFF9A00);
  static const orangeDark  = Color(0xFFE06200);
  static const orangeDeep  = Color(0xFFBF4D00);
  static const white       = Colors.white;
  static const buttonDisabledBg = Color(0xFFFFD699);
  static const bonusBg     = Color(0xFFFFAA22);
  static const inputShadow = Color(0x18000000);
}

// ── Typography helpers ───────────────────────────────────────────────────────

class DS {
  // Display — very bold titles
  static TextStyle display({double size = 28, Color color = Colors.white}) =>
      GoogleFonts.poppins(
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: color,
        letterSpacing: -0.3,
        height: 1.1,
      );

  // Label — ALL-CAPS small label / step text
  static TextStyle label({double size = 12, Color color = Colors.white}) =>
      GoogleFonts.poppins(
        fontSize: size,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: 1.4,
      );

  // Body — readable body text
  static TextStyle body({double size = 15, Color color = Colors.white, FontWeight weight = FontWeight.w500}) =>
      GoogleFonts.poppins(fontSize: size, fontWeight: weight, color: color);

  // Button — CTA text
  static TextStyle button({Color color = DassbetColors.orangeDark}) =>
      GoogleFonts.poppins(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: 0.2,
      );

  // Input text
  static TextStyle input() =>
      GoogleFonts.poppins(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: DassbetColors.orangeDark,
      );
}

// ── App bar with step badge + login shortcut ─────────────────────────────────

class DassbetAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int? step;
  final bool showBack;
  final bool showLoginShortcut; // shows "Se connecter" link during registration

  const DassbetAppBar({
    super.key,
    this.step,
    this.showBack = true,
    this.showLoginShortcut = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Logo
          Text('DASSBET',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 20,
                letterSpacing: 1.5,
              )),

          if (step != null) ...[
            const SizedBox(width: 8),
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.22),
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Text('$step',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  )),
            ),
          ],

          const Spacer(),

          // Bouton retour — toujours visible s'il est demandé, y compris
          // pendant l'inscription, pour pouvoir corriger une erreur.
          if (showBack) ...[
            GestureDetector(
              onTap: () => Navigator.maybePop(context),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 16),
              ),
            ),
            if (showLoginShortcut) const SizedBox(width: 8),
          ],

          // "Se connecter" shortcut during registration steps
          if (showLoginShortcut)
            GestureDetector(
              onTap: () {
                // pop all registration screens, push login
                Navigator.of(context).popUntil((r) => r.isFirst);
                Navigator.of(context).pushNamed('/login');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.5), width: 1),
                ),
                child: Text('Se connecter',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    )),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Step progress bar ─────────────────────────────────────────────────────────

class StepIndicator extends StatelessWidget {
  final int current;
  final int total;

  const StepIndicator({super.key, required this.current, required this.total});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('ÉTAPE $current SUR $total', style: DS.label(size: 11)),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(total, (i) {
            final done = i < current;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: done ? 32 : 18,
              height: 4,
              decoration: BoxDecoration(
                color: done ? Colors.white : Colors.white.withOpacity(0.30),
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }
}

// ── Input field ───────────────────────────────────────────────────────────────

class DassbetInput extends StatelessWidget {
  final String hint;
  final Widget? prefixIcon;
  final bool obscure;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;
  final Widget? suffixIcon;
  final String? label;
  final List<TextInputFormatter>? inputFormatters;

  const DassbetInput({
    super.key,
    required this.hint,
    this.prefixIcon,
    this.obscure = false,
    this.controller,
    this.keyboardType = TextInputType.text,
    this.onChanged,
    this.suffixIcon,
    this.label,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label!, style: DS.body(size: 13, weight: FontWeight.w600)),
          const SizedBox(height: 6),
        ],
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: DassbetColors.inputShadow,
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboardType,
            onChanged: onChanged,
            inputFormatters: inputFormatters,
            style: DS.input(),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: DS.input().copyWith(
                color: DassbetColors.orangeDark.withOpacity(0.35),
              ),
              prefixIcon: prefixIcon != null
                  ? Padding(
                      padding: const EdgeInsets.only(left: 16, right: 10),
                      child: prefixIcon,
                    )
                  : null,
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 0, minHeight: 0),
              suffixIcon: suffixIcon,
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Primary button ────────────────────────────────────────────────────────────

class DassbetButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  final IconData trailingIcon;

  const DassbetButton({
    super.key,
    required this.label,
    this.onTap,
    this.enabled = true,
    this.trailingIcon = Icons.arrow_forward_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          color: enabled ? Colors.white : Colors.white.withOpacity(0.45),
          borderRadius: BorderRadius.circular(14),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  )
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label,
                style: DS.button(
                  color: enabled
                      ? DassbetColors.orangeDark
                      : DassbetColors.orangeDark.withOpacity(0.45),
                )),
            const SizedBox(width: 8),
            Icon(trailingIcon,
                color: enabled
                    ? DassbetColors.orangeDark
                    : DassbetColors.orangeDark.withOpacity(0.45),
                size: 18),
          ],
        ),
      ),
    );
  }
}

// ── Choice tile ───────────────────────────────────────────────────────────────

class DassbetChoiceTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const DassbetChoiceTile({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.white.withOpacity(0.18),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? Colors.white
                : Colors.white.withOpacity(0.35),
            width: 1.5,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        child: Row(
          children: [
            Icon(icon,
                color: selected ? DassbetColors.orangeDark : Colors.white,
                size: 22),
            const SizedBox(width: 14),
            Text(label,
                style: GoogleFonts.poppins(
                  color: selected ? DassbetColors.orangeDark : Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  letterSpacing: 0.8,
                )),
            const Spacer(),
            if (selected)
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: DassbetColors.orangeDark,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 14),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Bonus banner ──────────────────────────────────────────────────────────────

class BonusBanner extends StatelessWidget {
  final String text;

  const BonusBanner({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.20),
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: Colors.white.withOpacity(0.45), width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events_rounded,
              color: Colors.white, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                )),
          ),
        ],
      ),
    );
  }
}

// ── En-tête simple avec retour (écrans secondaires : paramètres, etc.) ───────

class DassbetHeader extends StatelessWidget {
  final String title;

  const DassbetHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.22),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 16),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(title,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 19)),
          ),
        ],
      ),
    );
  }
}

// ── Error hint text ───────────────────────────────────────────────────────────

class DassbetErrorHint extends StatelessWidget {
  final String text;

  const DassbetErrorHint({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.info_outline_rounded, color: Colors.white, size: 15),
        const SizedBox(width: 6),
        Text(text,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            )),
      ],
    );
  }
}
