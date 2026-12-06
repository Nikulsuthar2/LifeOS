import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Signature LifeOS slash-circle logo mark seen in the Cosmic UI header.
class LifeOsLogoMark extends StatelessWidget {
  final double size;
  final Color? color;

  const LifeOsLogoMark({super.key, this.size = 26, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.cosmicIndigo;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LogoMarkPainter(color: c),
      ),
    );
  }
}

class _LogoMarkPainter extends CustomPainter {
  final Color color;
  _LogoMarkPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [AppColors.cosmicIndigoGlow, color],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, paint);

    // Diagonal cutout slash
    final slashPaint = Paint()
      ..color = AppColors.darkBackground
      ..strokeWidth = size.width * 0.12
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.28, size.height * 0.72),
      Offset(size.width * 0.72, size.height * 0.28),
      slashPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _LogoMarkPainter oldDelegate) => oldDelegate.color != color;
}

/// Elevated Cosmic card with optional left accent stripe and crisp translucent border.
class CosmicCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? leftAccentColor;
  final VoidCallback? onTap;
  final double borderRadius;

  const CosmicCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.leftAccentColor,
    this.onTap,
    this.borderRadius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.lightBorder;

    Widget content = Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: leftAccentColor != null
            ? IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 4,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            leftAccentColor!,
                            leftAccentColor!.withValues(alpha: 0.4),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: padding,
                        child: child,
                      ),
                    ),
                  ],
                ),
              )
            : Padding(
                padding: padding,
                child: child,
              ),
      ),
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(borderRadius),
          child: content,
        ),
      );
    }
    return content;
  }
}

/// Smooth gradient circular progress ring with centered content.
class CosmicProgressRing extends StatelessWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final List<Color> gradientColors;
  final Widget? center;

  const CosmicProgressRing({
    super.key,
    required this.progress,
    this.size = 64,
    this.strokeWidth = 7,
    this.gradientColors = const [AppColors.cosmicIndigoGlow, AppColors.cosmicIndigo],
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: progress.clamp(0.0, 1.0),
              strokeWidth: strokeWidth,
              trackColor: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFE4E4EA),
              gradientColors: gradientColors,
            ),
          ),
          ?center,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final List<Color> gradientColors;

  _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.gradientColors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        colors: gradientColors,
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      sweepPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.trackColor != trackColor;
}

/// Atmospheric starry night mountain & moon header backdrop.
class CosmicAtmosphericHeader extends StatelessWidget {
  final Widget child;

  const CosmicAtmosphericHeader({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        if (isDark)
          Positioned.fill(
            child: CustomPaint(
              painter: _NightMountainPainter(),
            ),
          ),
        child,
      ],
    );
  }
}

class _NightMountainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Soft radial top-right cosmic glow
    final bgPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.75, -0.5),
        radius: 1.1,
        colors: [
          AppColors.cosmicIndigo.withValues(alpha: 0.24),
          AppColors.cosmicBgTop.withValues(alpha: 0.45),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // Subtle stars
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.35);
    const stars = [
      Offset(0.58, 0.22),
      Offset(0.67, 0.14),
      Offset(0.74, 0.28),
      Offset(0.89, 0.16),
      Offset(0.93, 0.32),
      Offset(0.62, 0.40),
    ];
    for (final s in stars) {
      canvas.drawCircle(Offset(size.width * s.dx, size.height * s.dy), 1.1, starPaint);
    }

    // Soft glowing moon on top-right
    final moonCenter = Offset(size.width * 0.84, size.height * 0.36);
    final moonGlow = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawCircle(moonCenter, 18, moonGlow);
    canvas.drawCircle(
      moonCenter,
      10,
      Paint()..color = const Color(0xFFE9E6FF).withValues(alpha: 0.82),
    );

    // Distant mountain ridge silhouette
    final ridgePath = Path()
      ..moveTo(size.width * 0.42, size.height)
      ..lineTo(size.width * 0.56, size.height * 0.70)
      ..lineTo(size.width * 0.66, size.height * 0.84)
      ..lineTo(size.width * 0.79, size.height * 0.55)
      ..lineTo(size.width * 0.92, size.height * 0.78)
      ..lineTo(size.width, size.height * 0.66)
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      ridgePath,
      Paint()
        ..color = const Color(0xFF141428).withValues(alpha: 0.75)
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Motivational / progress banner card with soft wave ridge accent.
class CosmicBannerCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const CosmicBannerCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF18182E), const Color(0xFF121222)]
              : [const Color(0xFFF3F2FF), Colors.white],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : AppColors.lightBorder,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: CustomPaint(
          painter: _WaveBannerPainter(isDark: isDark),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _WaveBannerPainter extends CustomPainter {
  final bool isDark;
  _WaveBannerPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.45, size.height)
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.15,
        size.width,
        size.height * 0.55,
      )
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.cosmicIndigo.withValues(alpha: isDark ? 0.14 : 0.08)
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _WaveBannerPainter oldDelegate) => oldDelegate.isDark != isDark;
}

/// Horizontal pill-tab selector matching the reference screens.
class CosmicFilterPills<T> extends StatelessWidget {
  final List<T> items;
  final T selected;
  final String Function(T) labelBuilder;
  final ValueChanged<T> onSelected;

  const CosmicFilterPills({
    super.key,
    required this.items,
    required this.selected,
    required this.labelBuilder,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
        ? const Color(0xFF141416)
        : Colors.white;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((item) {
          final isSelected = item == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: InkWell(
              onTap: () => onSelected(item),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? primary
                      : (isDark ? AppColors.darkCardElevated : const Color(0xFFF2F2F7)),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? primary
                        : (isDark ? Colors.white.withValues(alpha: 0.07) : AppColors.lightBorder),
                  ),
                ),
                child: Text(
                  labelBuilder(item),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected
                        ? onPrimary
                        : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Sleek inset segmented tab bar (replaces individual chip buttons).
class CosmicSegmentedTabs<T> extends StatelessWidget {
  final List<T> items;
  final T selected;
  final String Function(T) labelBuilder;
  final ValueChanged<T> onSelected;
  final bool isScrollable;

  const CosmicSegmentedTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.labelBuilder,
    required this.onSelected,
    this.isScrollable = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
        ? const Color(0xFF141416)
        : Colors.white;

    Widget buildTab(T item) {
      final isSelected = item == selected;
      return InkWell(
        onTap: () => onSelected(item),
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            labelBuilder(item),
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              color: isSelected
                  ? onPrimary
                  : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : const Color(0xFFF2F2F7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.08) : AppColors.lightBorder,
        ),
      ),
      child: isScrollable
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: items.map((item) => buildTab(item)).toList(),
              ),
            )
          : Row(
              children: items.map((item) => Expanded(child: buildTab(item))).toList(),
            ),
    );
  }
}
