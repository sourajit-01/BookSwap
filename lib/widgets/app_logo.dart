import 'package:flutter/material.dart';

/// The BookSwap logo mark. Set [inverted] to use it on a primary-coloured background.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72, this.inverted = false});

  final double size;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: inverted ? scheme.onPrimary : scheme.primary,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(
        Icons.auto_stories_rounded,
        size: size * 0.55,
        color: inverted ? scheme.primary : scheme.onPrimary,
      ),
    );
  }
}
