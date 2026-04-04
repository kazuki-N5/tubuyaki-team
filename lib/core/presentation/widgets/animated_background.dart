import 'dart:math';
import 'package:flutter/material.dart';

class AnimatedBackground extends StatefulWidget {
  final Widget child;
  const AnimatedBackground({super.key, required this.child});

  @override
  State<AnimatedBackground> createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // メイン画面（MainLayoutScreen）の配色と統一感を持たせたプレミアムな配色
    final color1 = isDark ? const Color(0xFF121212) : Colors.white;
    final color2Low = isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF5F5F5);
    final color2High = isDark ? const Color(0xFF252525) : const Color(0xFFEEEEEE);
    final color3 = isDark ? const Color(0xFF121212) : Colors.white;

    return Stack(
      children: [
        // Breathing Background Gradient
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color1,
                    Color.lerp(
                      color2Low,
                      color2High,
                      (sin(_controller.value * 2 * pi) + 1) / 2,
                    )!,
                    color3,
                  ],
                ),
              ),
            );
          },
        ),
        widget.child,
      ],
    );
  }
}
