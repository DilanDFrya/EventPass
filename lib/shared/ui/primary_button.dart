import 'package:flutter/material.dart';

/// Reusable primary call-to-action button used across EventPass features.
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
    final effectiveOnPressed = isLoading ? null : onPressed;
    final child = isLoading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(label);

    final style = FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
    );

    if (icon != null && !isLoading) {
      return FilledButton.icon(
        onPressed: effectiveOnPressed,
        style: style,
        icon: Icon(icon),
        label: child,
      );
    }

    return FilledButton(
      onPressed: effectiveOnPressed,
      style: style,
      child: child,
    );
  }
}
