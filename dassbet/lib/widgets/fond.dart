import 'package:flutter/material.dart';

class Fond extends StatelessWidget {
  final Widget child;

  const Fond ({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFAA00), Color(0xFFFF6500)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            // Background lightning bolts
            Positioned(top: 170, left: 18,
                child: _Bolt(size: 64, opacity: 0.18)),
            Positioned(top: 260, right: 30,
                child: _Bolt(size: 90, opacity: 0.13)),
            Positioned(top: 340, left: 90,
                child: _Bolt(size: 48, opacity: 0.12)),
            Positioned(bottom: 220, right: 14,
                child: _Bolt(size: 60, opacity: 0.14)),
            Positioned(bottom: 120, left: 22,
                child: _Bolt(size: 44, opacity: 0.11)),
            // Dots
            Positioned(top: 210, left: 170,
                child: _Dot(size: 7, opacity: 0.35)),
            Positioned(top: 370, right: 110,
                child: _Dot(size: 5, opacity: 0.25)),
            Positioned(bottom: 190, left: 150,
                child: _Dot(size: 9, opacity: 0.22)),
            // Dice top-right
            Positioned(top: 60, right: -18, child: _Dice(size: 88)),
            // Dice bottom-right
            Positioned(bottom: 60, right: -22, child: _Dice(size: 70)),
            // Content
            SafeArea(child: child),
          ],
        ),
      ),
    );
  }
}

class _Bolt extends StatelessWidget {
  final double size;
  final double opacity;
  const _Bolt({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: opacity,
        child: Icon(Icons.bolt_rounded, size: size, color: const Color(0xFFBF4D00)),
      );
}

class _Dot extends StatelessWidget {
  final double size;
  final double opacity;
  const _Dot({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: opacity,
        child: Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            color: Color(0xFFBF4D00),
            shape: BoxShape.circle,
          ),
        ),
      );
}

class _Dice extends StatelessWidget {
  final double size;
  const _Dice({required this.size});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.28,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFFE06200),
          borderRadius: BorderRadius.circular(size * 0.2),
        ),
        child: GridView.count(
          crossAxisCount: 2,
          padding: EdgeInsets.all(size * 0.18),
          mainAxisSpacing: size * 0.08,
          crossAxisSpacing: size * 0.08,
          physics: const NeverScrollableScrollPhysics(),
          children: List.generate(
            4,
            (_) => Container(
              decoration: BoxDecoration(
                color: const Color(0xFFFF9A00),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
