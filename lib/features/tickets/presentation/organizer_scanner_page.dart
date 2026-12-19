import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:eventpass/app/theme.dart';
import 'package:eventpass/features/events/presentation/event_controllers.dart';
import 'package:eventpass/features/events/presentation/widgets/event_card.dart';
import 'package:eventpass/features/tickets/domain/check_in_result.dart';
import 'package:eventpass/features/tickets/domain/ticket_exception.dart';
import 'package:eventpass/features/tickets/presentation/ticket_controllers.dart';
import 'package:eventpass/shared/hardware/biometric_guard.dart';
import 'package:eventpass/shared/ui/premium_widgets.dart';

/// Organizer door scanner powered by `mobile_scanner`, with duplicate-scan
/// prevention, live check-in progress bar, and manual code entry fallback.
class OrganizerScannerPage extends ConsumerStatefulWidget {
  const OrganizerScannerPage({
    super.key,
    this.eventId,
  });

  final String? eventId;

  @override
  ConsumerState<OrganizerScannerPage> createState() =>
      _OrganizerScannerPageState();
}

class _OrganizerScannerPageState extends ConsumerState<OrganizerScannerPage> {
  final MobileScannerController _cameraController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _isProcessing = false;
  bool _unlocked = false;
  bool _checkingBiometrics = true;
  DateTime? _lastScanAt;
  String? _lastRawCode;

  @override
  void initState() {
    super.initState();
    Future.microtask(_unlockScanner);
  }

  Future<void> _unlockScanner() async {
    if (!mounted) return;
    setState(() => _checkingBiometrics = true);
    final reason = AppLocalizations.of(context).biometricScannerReason;
    final authenticated = await ref
        .read(biometricGuardProvider)
        .authenticate(reason: reason);
    if (!mounted) return;
    setState(() {
      _unlocked = authenticated;
      _checkingBiometrics = false;
    });
  }

  @override
  void dispose() {
    _cameraController.dispose();
    super.dispose();
  }

  Future<void> _handleCode(String rawCode) async {
    final code = rawCode.trim();
    if (code.isEmpty || _isProcessing) return;

    final now = DateTime.now();
    if (_lastRawCode == code &&
        _lastScanAt != null &&
        now.difference(_lastScanAt!) < const Duration(seconds: 3)) {
      return;
    }

    _lastRawCode = code;
    _lastScanAt = now;

    setState(() => _isProcessing = true);
    await ref
        .read(scannerControllerProvider.notifier)
        .scanQr(qrCode: code, eventId: widget.eventId);
    if (mounted) {
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _showManualEntryDialog() async {
    final l10n = AppLocalizations.of(context);
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _ManualCodeDialog(),
    );
    if (code != null && code.trim().isNotEmpty && mounted) {
      _lastRawCode = null;
      await _handleCode(code);
    } else if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      final _ = l10n;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scanAsync = ref.watch(scannerControllerProvider);
    final eventAsync = widget.eventId != null
        ? ref.watch(eventDetailsProvider(widget.eventId!))
        : null;

    return AmbientGlowBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(l10n.doorScanner),
        actions: _unlocked
            ? [
                IconButton(
                  tooltip: l10n.toggleTorch,
                  onPressed: () => _cameraController.toggleTorch(),
                  icon: const Icon(Icons.flash_on_rounded),
                ),
                IconButton(
                  tooltip: l10n.switchCamera,
                  onPressed: () => _cameraController.switchCamera(),
                  icon: const Icon(Icons.cameraswitch_rounded),
                ),
                IconButton(
                  tooltip: l10n.enterCodeManually,
                  onPressed: _showManualEntryDialog,
                  icon: const Icon(Icons.keyboard_alt_outlined),
                ),
              ]
            : null,
      ),
      body: !_unlocked
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: _checkingBiometrics
                    ? EventPassLoadingState(label: l10n.verifyingIdentity)
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 96,
                            height: 96,
                            decoration: BoxDecoration(
                              gradient: AppTheme.brandGradient,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.brandIndigo.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.fingerprint_rounded,
                              size: 52,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l10n.scannerLockedTitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.scannerLockedSubtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: _unlockScanner,
                            icon: const Icon(Icons.lock_open_rounded),
                            label: Text(l10n.unlockScanner),
                          ),
                        ],
                      ),
              ),
            )
          : Column(
        children: [
          if (eventAsync != null)
            eventAsync.maybeWhen(
              data: (event) => Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                color: colorScheme.surfaceContainer,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.checkedInProgressLabel(
                            event.checkedInCount,
                            event.bookedCount,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '${(event.checkInRatio * 100).round()}%',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: event.checkInRatio,
                        minHeight: 7,
                      ),
                    ),
                  ],
                ),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _cameraController,
                  onDetect: (capture) {
                    final barcodes = capture.barcodes;
                    if (barcodes.isEmpty) return;
                    final rawValue = barcodes.first.rawValue;
                    if (rawValue != null) {
                      _handleCode(rawValue);
                    }
                  },
                  errorBuilder: (context, error) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.videocam_off_outlined,
                              size: 56,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.cameraUnavailable,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              error.errorDetails?.message ??
                                  l10n.useManualEntryHint,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _showManualEntryDialog,
                              icon: const Icon(Icons.keyboard_alt_outlined),
                              label: Text(l10n.enterCodeManually),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                Center(
                  child: IgnorePointer(
                    child: SizedBox(
                      width: 248,
                      height: 248,
                      child: CustomPaint(
                        painter: _ScannerCornerPainter(),
                      ),
                    ),
                  ),
                ),
                if (_isProcessing)
                  Container(
                    color: Colors.black.withValues(alpha: 0.45),
                    child: const EventPassLoadingState(compact: true),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: scanAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 10),
                    child: EventPassShimmerLoader(width: 180),
                  ),
                ),
                error: (err, _) => _ResultBanner(
                  color: colorScheme.errorContainer,
                  foreground: colorScheme.onErrorContainer,
                  icon: Icons.error_outline_rounded,
                  title: l10n.scanError,
                  subtitle:
                      err is TicketException ? err.message : err.toString(),
                  onDismiss: () =>
                      ref.read(scannerControllerProvider.notifier).clear(),
                ),
                data: (result) {
                  if (result == null) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.pointCameraAtQr,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _showManualEntryDialog,
                          icon: const Icon(Icons.keyboard_alt_outlined),
                          label: Text(l10n.enterCodeManually),
                        ),
                      ],
                    );
                  }

                  final (bg, fg, icon, heading) = switch (result.outcome) {
                    CheckInOutcome.checkedIn => (
                      const Color(0xFFD1FAE5),
                      const Color(0xFF065F46),
                      Icons.verified_rounded,
                      l10n.scanCheckedInTitle,
                    ),
                    CheckInOutcome.alreadyCheckedIn => (
                      const Color(0xFFFEF3C7),
                      const Color(0xFF92400E),
                      Icons.warning_amber_rounded,
                      l10n.scanDuplicateTitle,
                    ),
                    CheckInOutcome.cancelled => (
                      colorScheme.errorContainer,
                      colorScheme.onErrorContainer,
                      Icons.cancel_rounded,
                      l10n.scanCancelledTitle,
                    ),
                    CheckInOutcome.invalid => (
                      colorScheme.errorContainer,
                      colorScheme.onErrorContainer,
                      Icons.gpp_bad_rounded,
                      l10n.scanInvalidTitle,
                    ),
                  };

                  final extra = result.ticket?.checkedInAt != null &&
                          result.outcome == CheckInOutcome.alreadyCheckedIn
                      ? '\n${result.ticket!.attendeeName} • ${formatEventDateTime(context, result.ticket!.checkedInAt!)}'
                      : result.ticket != null
                          ? '\n${result.ticket!.attendeeName} • ${result.ticket!.eventTitle}'
                          : '';

                  return _ResultBanner(
                    color: bg,
                    foreground: fg,
                    icon: icon,
                    title: heading,
                    subtitle: '${result.message}$extra',
                    onDismiss: () {
                      _lastRawCode = null;
                      ref.read(scannerControllerProvider.notifier).clear();
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }
}

class _ResultBanner extends StatelessWidget {
  const _ResultBanner({
    required this.color,
    required this.foreground,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onDismiss,
  });

  final Color color;
  final Color foreground;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foreground, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(color: foreground),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: Icon(Icons.close_rounded, color: foreground),
          ),
        ],
      ),
    );
  }
}

class _ManualCodeDialog extends StatefulWidget {
  const _ManualCodeDialog();

  @override
  State<_ManualCodeDialog> createState() => _ManualCodeDialogState();
}

class _ManualCodeDialogState extends State<_ManualCodeDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.enterCodeManually),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(
          hintText: 'EP:XXXXXXXX:XXXXXXXXXXXX',
          prefixIcon: Icon(Icons.qr_code_rounded),
        ),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(l10n.validateTicket),
        ),
      ],
    );
  }
}

class _ScannerCornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const len = 34.0;
    const r = 18.0;
    final w = size.width;
    final h = size.height;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..lineTo(len, 0),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(w - len, 0)
        ..lineTo(w - r, 0)
        ..quadraticBezierTo(w, 0, w, r)
        ..lineTo(w, len),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, h - len)
        ..lineTo(0, h - r)
        ..quadraticBezierTo(0, h, r, h)
        ..lineTo(len, h),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(w - len, h)
        ..lineTo(w - r, h)
        ..quadraticBezierTo(w, h, w, h - r)
        ..lineTo(w, h - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
