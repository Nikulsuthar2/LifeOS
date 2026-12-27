import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/routine.dart';
import '../../../core/models/task.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/time_utils.dart';
import '../models/today_timeline.dart';

/// Full-width 15-minute calendar grid view for Today:
/// - Exact equal 15-minute grid lines (15m thin, 30m medium, 1h labeled)
/// - Routine blocks as tinted bands with their label placed just above the start line
/// - Draggable task blocks (long-press & drag to reschedule in 15m steps)
/// - Bottom resize handle on each task block to stretch/shrink duration in 15m steps
class TodayGridView extends StatefulWidget {
  final List<RoutineBlock> routineBlocks;
  final List<TaskItem> tasks;
  final int nowMinutes;
  final AppCategory Function(TaskItem) categoryForTask;
  final void Function(TaskItem) onTaskTap;
  final void Function(TaskItem) onToggleTask;
  final void Function(TaskItem task, String newScheduledTime) onRescheduleTask;
  final void Function(TaskItem task, int newEstimateMinutes) onResizeTask;
  final VoidCallback onRoutineTap;

  const TodayGridView({
    super.key,
    required this.routineBlocks,
    required this.tasks,
    required this.nowMinutes,
    required this.categoryForTask,
    required this.onTaskTap,
    required this.onToggleTask,
    required this.onRescheduleTask,
    required this.onResizeTask,
    required this.onRoutineTap,
  });

  @override
  State<TodayGridView> createState() => _TodayGridViewState();
}

class _TodayGridViewState extends State<TodayGridView> {
  static const double _slotHeight15m = 28.0; // 112px per hour
  static const double _hourHeight = _slotHeight15m * 4;
  static const double _gutterWidth = 84.0;
  static const double _topPadding = 12.0;

  // Active move state
  String? _draggingTaskId;
  int? _dragPreviewStartMin;
  double _dragStartLocalY = 0;
  int _dragOriginStartMin = 0;

  // Active resize state
  String? _resizingTaskId;
  int? _resizePreviewDuration;
  double _resizeAccumulatedDy = 0;
  int _resizeOriginDuration = 30;

  int _snapTo15(int minutes) => ((minutes / 15).round() * 15);

  static String _formatHHmm(int totalMinutes) {
    final normalized = totalMinutes.clamp(0, 1439);
    final h = (normalized ~/ 60).toString().padLeft(2, '0');
    final m = (normalized % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String _format12hFromMinutes(int totalMinutes) {
    final normalized = totalMinutes % 1440;
    final h = (normalized ~/ 60).toString().padLeft(2, '0');
    final m = (normalized % 60).toString().padLeft(2, '0');
    return TimeUtils.formatTo12Hour('$h:$m');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated = isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final scheduledTasks = widget.tasks
        .where((t) => !t.isAllDay && parseMinutesOfDay(t.scheduledTime) != null)
        .toList();

    // Determine visible hour window [startHour, endHour]
    int minMinute = 6 * 60;
    int maxMinute = 22 * 60;

    for (final b in widget.routineBlocks) {
      final s = parseMinutesOfDay(b.startTime);
      final e = parseMinutesOfDay(b.endTime);
      if (s != null && s < minMinute) minMinute = s;
      if (e != null && s != null) {
        final effectiveEnd = e <= s ? 24 * 60 : e;
        if (effectiveEnd > maxMinute) maxMinute = effectiveEnd;
      }
    }
    for (final t in scheduledTasks) {
      final s = parseMinutesOfDay(t.scheduledTime)!;
      final dur = t.estimateMinutes > 0 ? t.estimateMinutes : 30;
      if (s < minMinute) minMinute = s;
      if (s + dur > maxMinute) maxMinute = (s + dur).clamp(0, 24 * 60).toInt();
    }

    final startHour = (minMinute ~/ 60).clamp(0, 23);
    final endHour = ((maxMinute + 59) ~/ 60).clamp(startHour + 1, 24);
    final totalHours = endHour - startHour;
    final totalHeight = totalHours * _hourHeight;
    final startOffsetMin = startHour * 60;

    return Container(
      key: const Key('today_grid_view'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(color: border),
          bottom: BorderSide(color: border),
        ),
      ),
      padding: const EdgeInsets.only(right: AppSpacing.md, bottom: AppSpacing.md),
      child: SizedBox(
        height: _topPadding + totalHeight + 12,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // 1. Exact equal-spaced 15m / 30m / 1h horizontal gridlines & independent hour labels
            for (int m = 0; m <= totalHours * 60; m += 15) ...[
              Builder(
                builder: (context) {
                  final y = _topPadding + (m / 60.0) * _hourHeight;
                  final isHour = m % 60 == 0;
                  final isHalfHour = m % 60 == 30;
                  final thickness = isHour ? 1.0 : (isHalfHour ? 0.75 : 0.45);
                  final tickWidth = isHour ? 6.0 : (isHalfHour ? 4.0 : 2.0);
                  final lineColor = isHour
                      ? border
                      : (isHalfHour
                          ? border.withValues(alpha: 0.6)
                          : border.withValues(alpha: 0.28));

                  return Positioned(
                    top: y - thickness / 2,
                    left: _gutterWidth - tickWidth,
                    right: 0,
                    height: thickness,
                    child: Container(color: lineColor),
                  );
                },
              ),
              if (m % 60 == 0)
                Positioned(
                  top: _topPadding + (m / 60.0) * _hourHeight - 8,
                  left: 0,
                  width: _gutterWidth - 10,
                  height: 16,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      TimeUtils.formatHour(((startOffsetMin + m) % 1440) ~/ 60),
                      style: AppTypography.tabular(
                        AppTypography.caption(color: textSecondary).copyWith(fontSize: 11),
                      ),
                    ),
                  ),
                ),
            ],

            // 2. Routine blocks as vertical color bands + label placed ABOVE start line
            for (final block in widget.routineBlocks) ...[
              Builder(
                builder: (context) {
                  final bStart = parseMinutesOfDay(block.startTime) ?? 0;
                  var bEnd = parseMinutesOfDay(block.endTime) ?? (bStart + 60);
                  if (bEnd <= bStart) bEnd = 24 * 60;

                  final clampedStart = bStart.clamp(startOffsetMin, endHour * 60).toInt();
                  final clampedEnd = bEnd.clamp(startOffsetMin, endHour * 60).toInt();
                  if (clampedEnd <= clampedStart) return const SizedBox.shrink();

                  final top = _topPadding + ((clampedStart - startOffsetMin) / 60.0) * _hourHeight;
                  final height = ((clampedEnd - clampedStart) / 60.0) * _hourHeight;
                  final blockColor = Color(block.colorValue);

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Tinted routine band aligned exactly to [start, end)
                      Positioned(
                        top: top,
                        left: _gutterWidth + 2,
                        right: 0,
                        height: height,
                        child: GestureDetector(
                          onTap: widget.onRoutineTap,
                          child: Container(
                            decoration: BoxDecoration(
                              color: blockColor.withValues(alpha: isDark ? 0.13 : 0.09),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              border: Border(
                                left: BorderSide(color: blockColor, width: 3),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Small routine label in the left time gutter (label first, dot aligned right)
                      Positioned(
                        top: top + 10,
                        left: 4,
                        width: _gutterWidth - 10,
                        child: GestureDetector(
                          onTap: widget.onRoutineTap,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  block.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.right,
                                  style: AppTypography.caption(
                                    color: blockColor,
                                  ).copyWith(
                                    fontSize: 9.5,
                                    height: 1.15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: blockColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],

            // 3. Scheduled tasks (draggable via long-press + resizable via bottom handle)
            for (final task in scheduledTasks) ...[
              Builder(
                builder: (context) {
                  final baseStart = parseMinutesOfDay(task.scheduledTime)!;
                  final baseDur = task.estimateMinutes > 0 ? task.estimateMinutes : 30;
                  final isDragging = _draggingTaskId == task.id;
                  final isResizing = _resizingTaskId == task.id;

                  final tStart = isDragging && _dragPreviewStartMin != null
                      ? _dragPreviewStartMin!
                      : baseStart;
                  final dur = isResizing && _resizePreviewDuration != null
                      ? _resizePreviewDuration!
                      : baseDur;

                  final tEnd = (tStart + dur).clamp(startOffsetMin, endHour * 60).toInt();
                  if (tEnd <= startOffsetMin || tStart >= endHour * 60) {
                    return const SizedBox.shrink();
                  }

                  final top = _topPadding + ((tStart - startOffsetMin) / 60.0) * _hourHeight;
                  final rawHeight = ((tEnd - tStart) / 60.0) * _hourHeight;
                  final height = rawHeight.clamp(28.0, double.infinity);
                  final isCompact = height < 44;
                  final cat = widget.categoryForTask(task);
                  final timeRange =
                      '${_format12hFromMinutes(tStart)} – ${_format12hFromMinutes(tStart + dur)}';

                  return Positioned(
                    top: top,
                    left: _gutterWidth + 12,
                    right: 4,
                    height: height,
                    child: GestureDetector(
                      onTap: () => widget.onTaskTap(task),
                      onLongPressStart: (details) {
                        HapticFeedback.mediumImpact();
                        setState(() {
                          _draggingTaskId = task.id;
                          _dragOriginStartMin = baseStart;
                          _dragPreviewStartMin = baseStart;
                          _dragStartLocalY = details.globalPosition.dy;
                        });
                      },
                      onLongPressMoveUpdate: (details) {
                        if (_draggingTaskId != task.id) return;
                        final dy = details.globalPosition.dy - _dragStartLocalY;
                        final deltaMin = ((dy / _hourHeight) * 60).round();
                        final snapped = _snapTo15(_dragOriginStartMin + deltaMin)
                            .clamp(startOffsetMin, (endHour * 60) - dur)
                            .toInt();
                        if (snapped != _dragPreviewStartMin) {
                          HapticFeedback.selectionClick();
                          setState(() => _dragPreviewStartMin = snapped);
                        }
                      },
                      onLongPressEnd: (_) {
                        final targetMin = _dragPreviewStartMin;
                        setState(() {
                          _draggingTaskId = null;
                          _dragPreviewStartMin = null;
                        });
                        if (targetMin != null && targetMin != baseStart) {
                          widget.onRescheduleTask(task, _formatHHmm(targetMin));
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 80),
                        decoration: BoxDecoration(
                          color: isDragging || isResizing
                              ? surface
                              : (task.isCompleted
                                  ? elevated.withValues(alpha: 0.90)
                                  : surface.withValues(alpha: 0.97)),
                          borderRadius: BorderRadius.circular(AppRadius.inner),
                          border: Border.all(
                            color: isDragging || isResizing
                                ? primary
                                : (task.isCompleted
                                    ? border
                                    : cat.color.withValues(alpha: 0.50)),
                            width: isDragging || isResizing ? 1.5 : 1.0,
                          ),
                          boxShadow: isDragging || isResizing
                              ? [
                                  BoxShadow(
                                    color: primary.withValues(alpha: 0.18),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ]
                              : null,
                        ),
                        child: Stack(
                          children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                10,
                                isCompact ? 2 : 6,
                                8,
                                isCompact ? 4 : 10,
                              ),
                              child: Row(
                                crossAxisAlignment:
                                    isCompact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: EdgeInsets.only(top: isCompact ? 0 : 5),
                                    child: Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: task.isCompleted ? textMuted : cat.color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          task.title,
                                          maxLines: height >= 76 ? 2 : 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.body(
                                            color: task.isCompleted ? textMuted : textPrimary,
                                          ).copyWith(
                                            fontSize: isCompact ? 12 : 13.5,
                                            height: isCompact ? 1.15 : 1.3,
                                            fontWeight: FontWeight.w600,
                                            decoration: task.isCompleted
                                                ? TextDecoration.lineThrough
                                                : null,
                                          ),
                                        ),
                                        if (height >= 44 || isDragging || isResizing) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            timeRange,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.tabular(
                                              AppTypography.caption(
                                                color: (isDragging || isResizing)
                                                    ? primary
                                                    : textSecondary,
                                              ).copyWith(
                                                fontSize: 11,
                                                fontWeight: (isDragging || isResizing)
                                                    ? FontWeight.w600
                                                    : FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    onTap: () {
                                      HapticFeedback.lightImpact();
                                      widget.onToggleTask(task);
                                    },
                                    child: Container(
                                      width: isCompact ? 16 : 20,
                                      height: isCompact ? 16 : 20,
                                      decoration: BoxDecoration(
                                        color: task.isCompleted ? primary : Colors.transparent,
                                        borderRadius: BorderRadius.circular(isCompact ? 4 : 5),
                                        border: Border.all(
                                          color: task.isCompleted ? primary : border,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: task.isCompleted
                                          ? Icon(
                                              Icons.check_rounded,
                                              size: isCompact ? 11 : 13,
                                              color: Theme.of(context).colorScheme.onPrimary,
                                            )
                                          : null,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Bottom resize handle (eager vertical drag wins over scroll)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              height: 16,
                              child: RawGestureDetector(
                                behavior: HitTestBehavior.opaque,
                                gestures: {
                                  _EagerVerticalDragRecognizer:
                                      GestureRecognizerFactoryWithHandlers<
                                          _EagerVerticalDragRecognizer>(
                                    () => _EagerVerticalDragRecognizer(),
                                    (_EagerVerticalDragRecognizer instance) {
                                      instance.onStart = (_) {
                                        HapticFeedback.selectionClick();
                                        setState(() {
                                          _resizingTaskId = task.id;
                                          _resizeOriginDuration = baseDur;
                                          _resizePreviewDuration = baseDur;
                                          _resizeAccumulatedDy = 0;
                                        });
                                      };
                                      instance.onUpdate = (details) {
                                        if (_resizingTaskId != task.id) return;
                                        _resizeAccumulatedDy += details.delta.dy;
                                        final deltaMin =
                                            ((_resizeAccumulatedDy / _hourHeight) * 60).round();
                                        final nextDur = _snapTo15(_resizeOriginDuration + deltaMin)
                                            .clamp(15, 480)
                                            .toInt();
                                        if (nextDur != _resizePreviewDuration) {
                                          HapticFeedback.selectionClick();
                                          setState(() => _resizePreviewDuration = nextDur);
                                        }
                                      };
                                      instance.onEnd = (_) {
                                        final finalDur = _resizePreviewDuration;
                                        setState(() {
                                          _resizingTaskId = null;
                                          _resizePreviewDuration = null;
                                          _resizeAccumulatedDy = 0;
                                        });
                                        if (finalDur != null && finalDur != baseDur) {
                                          widget.onResizeTask(task, finalDur);
                                        }
                                      };
                                      instance.onCancel = () {
                                        setState(() {
                                          _resizingTaskId = null;
                                          _resizePreviewDuration = null;
                                          _resizeAccumulatedDy = 0;
                                        });
                                      };
                                    },
                                  ),
                                },
                                child: Center(
                                  child: Container(
                                    width: 28,
                                    height: 3,
                                    margin: const EdgeInsets.only(top: 6),
                                    decoration: BoxDecoration(
                                      color: isResizing
                                          ? primary
                                          : border.withValues(alpha: 0.9),
                                      borderRadius: BorderRadius.circular(AppRadius.pill),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],

            // 4. Current time indicator
            if (widget.nowMinutes >= startOffsetMin && widget.nowMinutes <= endHour * 60)
              Positioned(
                top: _topPadding + ((widget.nowMinutes - startOffsetMin) / 60.0) * _hourHeight - 4,
                left: _gutterWidth - 4,
                right: 0,
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: primary, shape: BoxShape.circle),
                    ),
                    Expanded(
                      child: Container(height: 1.5, color: primary),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Immediately claims vertical drag on the small bottom resize handle so
/// parent scroll views don't steal the gesture.
class _EagerVerticalDragRecognizer extends VerticalDragGestureRecognizer {
  @override
  void addPointer(PointerDownEvent event) {
    super.addPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
