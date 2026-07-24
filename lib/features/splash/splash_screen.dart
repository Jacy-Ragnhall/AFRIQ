import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/afriq_colors.dart';
import '../common/afriq_logo.dart';

/// The animated launch screen.
///
/// Takes over from the instant native splash and plays a smooth reveal of the
/// full AFRIQ lockup, then hands off to the app. The route it goes to is
/// always `/library`; the router's auth gate decides from there whether the
/// user actually lands there or is bounced to sign-in, so the splash never has
/// to know the auth state.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  // The lockup rises and fades in, settling with a gentle overshoot. The
  // wordmark half of the artwork reads a beat after the shield because the
  // whole thing scales from slightly below its final size.
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final Animation<double> _rise;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _scale = Tween(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutBack),
      ),
    );
    _rise = Tween(begin: 24.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();
    _goOnAfterAnimation();
  }

  Future<void> _goOnAfterAnimation() async {
    // Hold on the finished logo for a moment so it does not vanish the instant
    // the animation ends, then move on.
    await Future<void>.delayed(const Duration(milliseconds: 2100));
    if (mounted) context.go('/library');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        // The same wash the app uses, so the hand-off to the first screen is
        // seamless rather than a jump from flat white.
        decoration: const BoxDecoration(gradient: AfriqColors.canvasWash),
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Opacity(
                opacity: _fade.value,
                child: Transform.translate(
                  offset: Offset(0, _rise.value),
                  child: Transform.scale(scale: _scale.value, child: child),
                ),
              );
            },
            // Big: the lockup fills most of the screen width.
            child: const AfriqLockup(width: 300),
          ),
        ),
      ),
    );
  }
}
