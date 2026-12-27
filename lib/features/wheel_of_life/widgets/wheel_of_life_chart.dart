import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../models/wheel_of_life.dart';

enum WheelChartStyle {
  polar('Polar'),
  radar('Radar'),
  bars('Bars');

  final String label;
  const WheelChartStyle(this.label);
}

/// Interactive 9-slice Wheel of Life chart supporting Polar, Radar, and Bars styles:
/// - Clockwise from 12 o'clock: Friends, Family, Romantic | Heart, Mind, Body | Growth, Money, Mission
/// - Each area is rated 0..10
class WheelOfLifeChart extends StatelessWidget {
  final WheelSnapshot snapshot;
  final WheelSnapshot? compareSnapshot;
  final WheelArea? selectedArea;
  final ValueChanged<WheelArea>? onAreaTap;
  final double size;
  final bool compact;
  final WheelChartStyle style;

  const WheelOfLifeChart({
    super.key,
    required this.snapshot,
    this.compareSnapshot,
    this.selectedArea,
    this.onAreaTap,
    this.size = 280,
    this.compact = false,
    this.style = WheelChartStyle.polar,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final primary = Theme.of(context).colorScheme.primary;

    if (style == WheelChartStyle.bars && !compact) {
      return Column(
        children: [
          for (final area in WheelArea.values) ...[
            GestureDetector(
              onTap: onAreaTap == null ? null : () => onAreaTap!(area),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 72,
                      child: Text(
                        area.label,
                        style: AppTypography.caption(
                          color: selectedArea == area ? area.color : textSecondary,
                        ).copyWith(
                          fontWeight:
                              selectedArea == area ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Stack(
                        children: [
                          Container(
                            height: 12,
                            decoration: BoxDecoration(
                              color: border.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: snapshot.scoreFor(area) / 10.0,
                            child: Container(
                              height: 12,
                              decoration: BoxDecoration(
                                color: area.color.withValues(
                                  alpha: selectedArea == area ? 0.95 : 0.78,
                                ),
                                borderRadius: BorderRadius.circular(AppRadius.pill),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 34,
                      child: Text(
                        '${snapshot.scoreFor(area)}/10',
                        textAlign: TextAlign.right,
                        style: AppTypography.tabular(
                          AppTypography.caption(color: textPrimary)
                              .copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      );
    }

    return GestureDetector(
      onTapDown: onAreaTap == null
          ? null
          : (details) {
              final center = Offset(size / 2, size / 2);
              final dx = details.localPosition.dx - center.dx;
              final dy = details.localPosition.dy - center.dy;
              final dist = math.sqrt(dx * dx + dy * dy);
              if (dist < 10) return;

              // Start angle is -pi/2 (12 o'clock), clockwise
              var angle = math.atan2(dy, dx) + math.pi / 2;
              if (angle < 0) angle += 2 * math.pi;
              final sliceAngle = (2 * math.pi) / WheelArea.values.length;
              final idx = style == WheelChartStyle.radar
                  ? ((angle + sliceAngle / 2) % (2 * math.pi) ~/ sliceAngle)
                      .clamp(0, WheelArea.values.length - 1)
                  : (angle ~/ sliceAngle).clamp(0, WheelArea.values.length - 1);
              onAreaTap!(WheelArea.values[idx]);
            },
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _WheelOfLifePainter(
            snapshot: snapshot,
            compareSnapshot: compareSnapshot,
            selectedArea: selectedArea,
            borderColor: border,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            surfaceColor: surface,
            primaryColor: primary,
            compact: compact,
            style: style,
          ),
        ),
      ),
    );
  }
}

class _WheelOfLifePainter extends CustomPainter {
  final WheelSnapshot snapshot;
  final WheelSnapshot? compareSnapshot;
  final WheelArea? selectedArea;
  final Color borderColor;
  final Color textPrimary;
  final Color textSecondary;
  final Color surfaceColor;
  final Color primaryColor;
  final bool compact;
  final WheelChartStyle style;

  _WheelOfLifePainter({
    required this.snapshot,
    this.compareSnapshot,
    this.selectedArea,
    required this.borderColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.surfaceColor,
    required this.primaryColor,
    required this.compact,
    required this.style,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final labelMargin = compact ? 4.0 : 58.0;
    final outerRadius = (math.min(size.width, size.height) / 2) - labelMargin;
    final ringStep = outerRadius / 5;
    const startOffset = -math.pi / 2;
    const totalSlices = 9;
    final sliceSweep = (2 * math.pi) / totalSlices;

    // 1. Base circle & concentric rings (2, 4, 6, 8, 10)
    final ringPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    for (int i = 1; i <= 5; i++) {
      canvas.drawCircle(center, ringStep * i, ringPaint);
    }

    if (style == WheelChartStyle.radar) {
      // Radar polygon mode: vertices at (startOffset + i * sliceSweep)
      final polyPath = Path();
      final compPath = Path();
      final points = <Offset>[];

      for (int i = 0; i < totalSlices; i++) {
        final area = WheelArea.values[i];
        final angle = startOffset + i * sliceSweep;
        final r = (snapshot.scoreFor(area) / 10.0) * outerRadius;
        final pt = Offset(center.dx + r * math.cos(angle), center.dy + r * math.sin(angle));
        points.add(pt);
        if (i == 0) {
          polyPath.moveTo(pt.dx, pt.dy);
        } else {
          polyPath.lineTo(pt.dx, pt.dy);
        }

        if (compareSnapshot != null) {
          final compR = (compareSnapshot!.scoreFor(area) / 10.0) * outerRadius;
          final cPt = Offset(
            center.dx + compR * math.cos(angle),
            center.dy + compR * math.sin(angle),
          );
          if (i == 0) {
            compPath.moveTo(cPt.dx, cPt.dy);
          } else {
            compPath.lineTo(cPt.dx, cPt.dy);
          }
        }

        // Spoke
        final isPillarBoundary = i % 3 == 0;
        final spokePaint = Paint()
          ..color = isPillarBoundary ? textSecondary.withValues(alpha: 0.55) : borderColor
          ..strokeWidth = isPillarBoundary ? 1.3 : 0.8;
        canvas.drawLine(
          center,
          Offset(
            center.dx + outerRadius * math.cos(angle),
            center.dy + outerRadius * math.sin(angle),
          ),
          spokePaint,
        );
      }
      polyPath.close();
      canvas.drawPath(
        polyPath,
        Paint()
          ..color = primaryColor.withValues(alpha: 0.24)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        polyPath,
        Paint()
          ..color = primaryColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );

      if (compareSnapshot != null) {
        compPath.close();
        canvas.drawPath(
          compPath,
          Paint()
            ..color = textPrimary.withValues(alpha: 0.5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }

      // Colored dots on vertices
      for (int i = 0; i < totalSlices; i++) {
        final area = WheelArea.values[i];
        final isSel = selectedArea == area;
        canvas.drawCircle(points[i], isSel ? 5.5 : 4.0, Paint()..color = area.color);
      }

      if (!compact) {
        for (int i = 0; i < totalSlices; i++) {
          final area = WheelArea.values[i];
          final angle = startOffset + (i + 0.5) * sliceSweep;
          _drawRadialLabel(canvas, center, outerRadius, angle, area);
        }
      }
    } else {
      // Polar (Coxcomb) mode: 9 filled wedges
      for (int i = 0; i < totalSlices; i++) {
        final area = WheelArea.values[i];
        final score = snapshot.scoreFor(area);
        final r = (score / 10.0) * outerRadius;
        final startAngle = startOffset + i * sliceSweep;
        final isSelected = selectedArea == area;

        if (r > 0) {
          final fillPaint = Paint()
            ..color = area.color.withValues(alpha: isSelected ? 0.52 : 0.34)
            ..style = PaintingStyle.fill;

          final path = Path()
            ..moveTo(center.dx, center.dy)
            ..arcTo(Rect.fromCircle(center: center, radius: r), startAngle, sliceSweep, false)
            ..close();

          canvas.drawPath(path, fillPaint);

          final strokePaint = Paint()
            ..color = area.color.withValues(alpha: isSelected ? 1.0 : 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = isSelected ? 2.0 : 1.2;

          canvas.drawPath(path, strokePaint);
        }

        // Optional comparison outline
        if (compareSnapshot != null) {
          final compR = (compareSnapshot!.scoreFor(area) / 10.0) * outerRadius;
          if (compR > 0) {
            final compPaint = Paint()
              ..color = textPrimary.withValues(alpha: 0.55)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4;
            canvas.drawArc(
              Rect.fromCircle(center: center, radius: compR),
              startAngle,
              sliceSweep,
              false,
              compPaint,
            );
          }
        }
      }

      // Spokes (stronger spoke every 3 slices to separate Relationship, Health, Work)
      for (int i = 0; i < totalSlices; i++) {
        final angle = startOffset + i * sliceSweep;
        final isPillarBoundary = i % 3 == 0;
        final spokePaint = Paint()
          ..color = isPillarBoundary ? textSecondary.withValues(alpha: 0.6) : borderColor
          ..strokeWidth = isPillarBoundary ? 1.5 : 0.8;
        final end = Offset(
          center.dx + outerRadius * math.cos(angle),
          center.dy + outerRadius * math.sin(angle),
        );
        canvas.drawLine(center, end, spokePaint);
      }

      // Outer pillar arc indicators & area labels (when not compact)
      if (!compact) {
        for (int p = 0; p < WheelPillar.values.length; p++) {
          final pillar = WheelPillar.values[p];
          final pStart = startOffset + (p * 3) * sliceSweep + 0.03;
          final pSweep = (3 * sliceSweep) - 0.06;
          final arcPaint = Paint()
            ..color = pillar.color.withValues(alpha: 0.8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(
            Rect.fromCircle(center: center, radius: outerRadius + 6),
            pStart,
            pSweep,
            false,
            arcPaint,
          );
        }

        for (int i = 0; i < totalSlices; i++) {
          final area = WheelArea.values[i];
          final midAngle = startOffset + (i + 0.5) * sliceSweep;
          _drawRadialLabel(canvas, center, outerRadius, midAngle, area);
        }
      }
    }

    // 5. Center dot
    canvas.drawCircle(center, compact ? 3 : 5, Paint()..color = surfaceColor);
    canvas.drawCircle(
      center,
      compact ? 3 : 5,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  void _drawRadialLabel(
    Canvas canvas,
    Offset center,
    double outerRadius,
    double angle,
    WheelArea area,
  ) {
    final anchorRadius = outerRadius + 15;
    final cosA = math.cos(angle);
    final sinA = math.sin(angle);
    final pos = Offset(
      center.dx + anchorRadius * cosA,
      center.dy + anchorRadius * sinA,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: area.label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: selectedArea == area ? FontWeight.w700 : FontWeight.w500,
          color: selectedArea == area ? area.color : textSecondary,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final dx = pos.dx - tp.width * (0.5 - 0.5 * cosA);
    final dy = pos.dy - tp.height * (0.5 - 0.5 * sinA);
    tp.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(covariant _WheelOfLifePainter oldDelegate) {
    return oldDelegate.snapshot != snapshot ||
        oldDelegate.compareSnapshot != compareSnapshot ||
        oldDelegate.selectedArea != selectedArea ||
        oldDelegate.style != style ||
        oldDelegate.borderColor != borderColor;
  }
}
