import 'package:flutter/material.dart';

import 'package:eventpass/app/theme.dart';

/// Displays offline status, pending outbox sync counts, and a manual Sync action.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    this.isOffline = false,
    this.pendingCount = 0,
    this.isSyncing = false,
    this.message,
    this.onSyncTap,
  });

  final bool isOffline;
  final int pendingCount;
  final bool isSyncing;
  final String? message;
  final VoidCallback? onSyncTap;

  @override
  Widget build(BuildContext context) {
    if (!isOffline && pendingCount <= 0 && !isSyncing) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final label =
        message ??
        (isOffline ? l10n.offlineBannerDefault : l10n.pendingSyncChanges);

    final bgColor = isOffline
        ? colorScheme.errorContainer
        : colorScheme.tertiaryContainer;
    final fgColor = isOffline
        ? colorScheme.onErrorContainer
        : colorScheme.onTertiaryContainer;

    return Material(
      color: bgColor,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            if (isSyncing)
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: fgColor,
                ),
              )
            else
              Icon(
                isOffline ? Icons.wifi_off_rounded : Icons.sync_rounded,
                size: 18,
                color: fgColor,
              ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: fgColor,
                ),
              ),
            ),
            if (pendingCount > 0) ...[
              const SizedBox(width: 8),
              Text(
                '${l10n.pendingSync}: $pendingCount',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: fgColor,
                ),
              ),
            ],
            if (!isOffline && pendingCount > 0 && !isSyncing && onSyncTap != null)
              TextButton(
                onPressed: onSyncTap,
                style: TextButton.styleFrom(
                  foregroundColor: fgColor,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 28),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(l10n.syncNow),
              ),
          ],
        ),
      ),
    );
  }
}
