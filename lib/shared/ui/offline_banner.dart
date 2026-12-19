import 'package:flutter/material.dart';

import 'package:eventpass/app/theme.dart';

/// Displays offline status and pending outbox sync counts.
/// Wired to live connectivity and the SQLite outbox queue in Phase 5.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    this.isOffline = false,
    this.pendingCount = 0,
    this.message,
  });

  final bool isOffline;
  final int pendingCount;
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (!isOffline && pendingCount <= 0) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final label = message ?? l10n.offlineBannerDefault;

    return Material(
      color: isOffline
          ? colorScheme.errorContainer
          : colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(
              isOffline ? Icons.wifi_off_rounded : Icons.sync_rounded,
              size: 18,
              color: isOffline
                  ? colorScheme.onErrorContainer
                  : colorScheme.onTertiaryContainer,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isOffline
                      ? colorScheme.onErrorContainer
                      : colorScheme.onTertiaryContainer,
                ),
              ),
            ),
            if (pendingCount > 0) ...[
              const SizedBox(width: 8),
              Text(
                '${l10n.pendingSync}: $pendingCount',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isOffline
                      ? colorScheme.onErrorContainer
                      : colorScheme.onTertiaryContainer,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
