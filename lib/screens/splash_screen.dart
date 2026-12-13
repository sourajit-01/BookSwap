import 'package:flutter/services.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/app_logo.dart';
import 'auth_gate.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _forward();
      }
    });
  }

  Future<void> _forward() async {
    if (kReleaseMode) {
      await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
    }

    if (!mounted) return;

    try {
      await const MethodChannel('dev.bookswap/splash')
          .invokeMethod<void>('waitForNativeSplash')
          .timeout(const Duration(seconds: 5));
    } on MissingPluginException {
      // Non-Android platform.
    } on TimeoutException {
      // Continue if no native splash was displayed.
    }

    if (!mounted) return;

    await Future<void>.delayed(
      const Duration(milliseconds: 1500),
    );

    if (!mounted) return;

    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 260),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const AuthGate(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(
          opacity: animation,
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => const BookSwapSplashView();
}

class BookSwapSplashView extends StatelessWidget {
  const BookSwapSplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: .94, end: 1),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (context, value, child) => Transform.scale(
                scale: value,
                child: child,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppLogo(
                    size: 75,
                    inverted: dark,
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'BookSwap',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Give books a second life.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
