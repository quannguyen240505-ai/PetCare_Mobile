import 'package:flutter/material.dart';

import 'package:petcare_mobile/shared/theme/layout_tokens.dart';

enum BadgeTone { neutral, positive, attention, critical }

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.label, {super.key, this.tone = BadgeTone.neutral});
  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (background, foreground) = switch (tone) {
      BadgeTone.neutral => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      BadgeTone.positive => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      BadgeTone.attention => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      BadgeTone.critical => (colors.errorContainer, colors.onErrorContainer),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.small,
          vertical: AppSpacing.tiny,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(color: foreground),
        ),
      ),
    );
  }
}
