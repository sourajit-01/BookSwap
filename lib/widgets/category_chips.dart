import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';

/// Separates categories from the independent transaction filter. The visible
/// pills keep the compact reference shape, with a full 48dp hit region.
class CategoryChips extends StatelessWidget {
  const CategoryChips({
    super.key,
    required this.selected,
    required this.onSelected,
    this.revision = 0,
  });

  final String selected;
  final ValueChanged<String> onSelected;
  final int revision;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 48,
        child: ListView.separated(
          key: PageStorageKey('marketplace-categories-$revision'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: AppConstants.categories.length + 1,
          separatorBuilder: (_, index) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final value = index == 0
                ? AppConstants.allCategories
                : AppConstants.categories[index - 1];
            return MarketplaceChoice(
              label: value,
              selected: value == selected,
              onTap: () => onSelected(value),
            );
          },
        ),
      );
}

/// Shared reference-style pill with a large tap region but quiet visual weight.
class MarketplaceChoice extends StatelessWidget {
  const MarketplaceChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.compact = false,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final fg = selected ? color.onPrimaryContainer : color.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(25),
        onTap: onTap,
        child: Center(
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 150),
            constraints: const BoxConstraints(minHeight: 34),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 7 : 13,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? color.primaryContainer
                  : dark
                      ? color.surfaceContainer
                      : color.surface,
              border: Border.all(
                color: selected
                    ? color.primary.withValues(alpha: dark ? .27 : .14)
                    : color.outlineVariant,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null || selected) ...[
                  Icon(icon ?? Icons.check_rounded,
                      color: fg, size: compact ? 13 : 15),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: fg,
                      fontSize: compact ? 11 : 12,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
