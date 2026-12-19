import 'package:flutter/material.dart';

import 'package:eventpass/app/theme.dart';

/// Glowing rounded brand emblem used on Splash, Login, and Register screens.
class BrandLogoMark extends StatelessWidget {
  const BrandLogoMark({
    super.key,
    this.size = 64,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppTheme.brandGradient,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brandIndigo.withValues(alpha: 0.38),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Icon(
        Icons.confirmation_number_rounded,
        size: size * 0.52,
        color: Colors.white,
      ),
    );
  }
}

/// Subtle radial ambient gradient backdrop for hero/auth/splash views.
class AmbientGlowBackdrop extends StatelessWidget {
  const AmbientGlowBackdrop({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topGlow = isDark
        ? AppTheme.brandIndigo.withValues(alpha: 0.24)
        : AppTheme.brandIndigo.withValues(alpha: 0.12);
    final bottomGlow = isDark
        ? AppTheme.brandViolet.withValues(alpha: 0.20)
        : AppTheme.brandPink.withValues(alpha: 0.08);

    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.85, -0.85),
                  radius: 1.0,
                  colors: [topGlow, Colors.transparent],
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.9, 0.85),
                  radius: 0.95,
                  colors: [bottomGlow, Colors.transparent],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Perforated boarding-pass style dashed divider with semicircular side notches.
class TicketPerforationDivider extends StatelessWidget {
  const TicketPerforationDivider({
    super.key,
    this.notchColor,
    this.dashColor,
    this.notchRadius = 11,
  });

  final Color? notchColor;
  final Color? dashColor;
  final double notchRadius;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveNotchColor = notchColor ?? theme.scaffoldBackgroundColor;
    final effectiveDashColor =
        dashColor ?? theme.colorScheme.outlineVariant;

    return SizedBox(
      height: notchRadius * 2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: notchRadius + 6),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const dashWidth = 6.0;
                const dashGap = 5.0;
                final count =
                    (constraints.maxWidth / (dashWidth + dashGap)).floor();
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    count > 0 ? count : 1,
                    (_) => Container(
                      width: dashWidth,
                      height: 1.4,
                      decoration: BoxDecoration(
                        color: effectiveDashColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          PositionedDirectional(
            start: -notchRadius,
            child: Container(
              width: notchRadius * 2,
              height: notchRadius * 2,
              decoration: BoxDecoration(
                color: effectiveNotchColor,
                shape: BoxShape.circle,
                border: Border.all(color: effectiveDashColor, width: 1),
              ),
            ),
          ),
          PositionedDirectional(
            end: -notchRadius,
            child: Container(
              width: notchRadius * 2,
              height: notchRadius * 2,
              decoration: BoxDecoration(
                color: effectiveNotchColor,
                shape: BoxShape.circle,
                border: Border.all(color: effectiveDashColor, width: 1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Decorative geometric overlay giving generated event covers rich depth.
class DecorativeCoverPattern extends StatelessWidget {
  const DecorativeCoverPattern({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        PositionedDirectional(
          top: -30,
          end: -24,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
        ),
        PositionedDirectional(
          bottom: -44,
          start: -18,
          child: Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.10),
            ),
          ),
        ),
        PositionedDirectional(
          top: 18,
          start: 28,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.22),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Animated pill shimmer bar matching the web splash loader for seamless
/// branding during in-app session restoration and loading screens.
class EventPassShimmerLoader extends StatefulWidget {
  const EventPassShimmerLoader({
    super.key,
    this.width = 148,
    this.height = 4,
  });

  final double width;
  final double height;

  @override
  State<EventPassShimmerLoader> createState() => _EventPassShimmerLoaderState();
}

class _EventPassShimmerLoaderState extends State<EventPassShimmerLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1250),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppTheme.brandIndigo.withValues(alpha: 0.14);

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: DecoratedBox(
          decoration: BoxDecoration(color: trackColor),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final x = -1.1 + (_controller.value * 3.2);
              return FractionalTranslation(
                translation: Offset(x, 0),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: 0.55,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const LinearGradient(
                        colors: [
                          AppTheme.brandIndigo,
                          AppTheme.brandViolet,
                          Color(0xFF06B6D4),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Full centered EventPass loading placeholder matching the splash screen
/// (glowing emblem + Indigo/Violet/Cyan shimmer bar).
class EventPassLoadingState extends StatelessWidget {
  const EventPassLoadingState({
    super.key,
    this.label,
    this.compact = false,
  });

  final String? label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandLogoMark(size: compact ? 44 : 58),
            SizedBox(height: compact ? 14 : 18),
            EventPassShimmerLoader(width: compact ? 112 : 148),
            if (label != null) ...[
              const SizedBox(height: 12),
              Text(
                label!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Compact frosted translucent pill badge overlaid on cover images.
class GlassPill extends StatelessWidget {
  const GlassPill({
    super.key,
    required this.label,
    this.icon,
    this.backgroundColor,
    this.foregroundColor = Colors.white,
  });

  final String label;
  final IconData? icon;
  final Color? backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.black.withValues(alpha: 0.36),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foregroundColor),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
