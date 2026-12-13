import 'package:material_ui/material_ui.dart';
import 'app_logo.dart';

/// An airy editorial welcome, shared by sign-in, account creation and recovery.
class AuthPageFrame extends StatelessWidget {
  const AuthPageFrame({
    super.key,
    required this.title,
    required this.description,
    required this.content,
    this.eyebrow = 'THE BOOKSWAP COMMUNITY',
    this.showBack = false,
    this.footer,
  });

  final String title, description, eyebrow;
  final Widget content;
  final Widget? footer;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 27),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showBack)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          size: 17,
                        ),
                        label: const Text('Back to sign in'),
                      ),
                    ),
                  BookSwapAuthBanner(eyebrow: eyebrow),
                  const SizedBox(height: 23),
                  Text(
                    title,
                    style: t.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.96,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: t.textTheme.bodyMedium?.copyWith(
                      color: c.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 17),
                  content,
                  if (footer case final item?) ...[
                    const SizedBox(height: 10),
                    item,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BookSwapAuthBanner extends StatelessWidget {
  const BookSwapAuthBanner({
    super.key,
    required this.eyebrow,
  });

  final String eyebrow;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme;
    final dark = t.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AppLogo(
              size: 30,
              inverted: dark,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'BookSwap',
                style: t.textTheme.titleLarge,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'CAMPUS EDITION',
                textAlign: TextAlign.end,
                style: t.textTheme.labelSmall?.copyWith(
                  color: c.primary,
                  letterSpacing: .75,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: dark ? c.surfaceContainerHigh : const Color(0xfff6f5ee),
              border: Border.all(
                color: c.outlineVariant,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: LayoutBuilder(
              builder: (context, limits) {
                final wide = limits.maxWidth >= 290;

                return Stack(
                  children: [
                    if (wide)
                      Positioned(
                        right: 15,
                        top: 0,
                        bottom: 0,
                        width: 90,
                        child: ExcludeSemantics(
                          child: AppLogo(
                            size: 85,
                            inverted: dark,
                            artworkOnly: true,
                          ),
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        14,
                        16,
                        wide ? 107 : 14,
                        16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            eyebrow,
                            style: t.textTheme.labelSmall?.copyWith(
                              color: c.primary,
                              letterSpacing: .55,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Give books a second life.',
                            style: t.textTheme.headlineSmall?.copyWith(
                              height: 1.08,
                              letterSpacing: -.5,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Keep stories alive.',
                            style: t.textTheme.bodySmall?.copyWith(
                              color: c.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

