import 'package:flutter/material.dart';

import 'package:eventpass/app/theme.dart';

/// Signature gradient call-to-action button used across EventPass features.
/// Keeps a [FilledButton] internally so theme, accessibility, and widget-test
/// semantics remain fully standard.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final isEnabled = !isLoading && onPressed != null;
    final effectiveOnPressed = isLoading ? null : onPressed;
    final colorScheme = Theme.of(context).colorScheme;

    final child = isLoading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: Colors.white,
            ),
          )
        : Text(label);

    final style = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(50),
      backgroundColor: isEnabled ? Colors.transparent : null,
      disabledBackgroundColor: colorScheme.surfaceContainerHighest,
      foregroundColor: isEnabled ? Colors.white : colorScheme.onSurfaceVariant,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    );

    final button = (icon != null && !isLoading)
        ? FilledButton.icon(
            onPressed: effectiveOnPressed,
            style: style,
            icon: Icon(icon, size: 20),
            label: child,
          )
        : FilledButton(
            onPressed: effectiveOnPressed,
            style: style,
            child: child,
          );

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: isEnabled ? AppTheme.brandGradient : null,
        color: isEnabled ? null : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        boxShadow: isEnabled
            ? [
                BoxShadow(
                  color: AppTheme.brandIndigo.withValues(alpha: 0.30),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: button,
    );
  }
}
