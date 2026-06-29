import 'package:flutter/material.dart';

class GradientBackground extends StatelessWidget {
  const GradientBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF091A28), Color(0xFF122B3B), Color(0xFF1A3A4B)]
              : const [Color(0xFFE8F7FF), Color(0xFFDDF9F5), Color(0xFFF2FCFF)],
        ),
      ),
      child: child,
    );
  }
}
