import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/cosmic_widgets.dart';
import '../providers/focus_provider.dart';

class PomodoroTimerWidget extends ConsumerWidget {
  const PomodoroTimerWidget({super.key});

  Future<void> _showCustomMinutesDialog(BuildContext context, FocusTimerNotifier notifier) async {
    final controller = TextEditingController();
    final mins = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Custom Timer (Minutes)'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: 'Enter minutes (e.g. 40)',
            suffixText: 'min',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed > 0) {
                Navigator.pop(ctx, parsed.clamp(1, 180));
              }
            },
            child: const Text('Set Timer'),
          ),
        ],
      ),
    );
    if (mins != null) {
      notifier.setPreset(mins, 'focus');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
        ? const Color(0xFF141416)
        : Colors.white;
    final timerState = ref.watch(focusTimerProvider);
    final notifier = ref.read(focusTimerProvider.notifier);

    Color themeColor;
    if (timerState.sessionType == 'short_break') {
      themeColor = AppColors.shortBreak;
    } else if (timerState.sessionType == 'long_break') {
      themeColor = AppColors.longBreak;
    } else {
      themeColor = primary;
    }

    String currentPresetKey = 'custom';
    if (timerState.sessionType == 'focus' && timerState.totalSeconds == 25 * 60) {
      currentPresetKey = '25';
    } else if (timerState.sessionType == 'focus' && timerState.totalSeconds == 50 * 60) {
      currentPresetKey = '50';
    } else if (timerState.sessionType == 'short_break') {
      currentPresetKey = '5';
    } else if (timerState.sessionType == 'long_break') {
      currentPresetKey = '15';
    }

    return CosmicCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Non-chip Segmented Preset Selector
          CosmicSegmentedTabs<String>(
            items: const ['25', '50', '5', '15', 'custom'],
            selected: currentPresetKey,
            labelBuilder: (key) {
              switch (key) {
                case '25':
                  return '25m';
                case '50':
                  return '50m';
                case '5':
                  return '5m Break';
                case '15':
                  return '15m Break';
                default:
                  return 'Custom';
              }
            },
            onSelected: (key) {
              if (key == '25') {
                notifier.setPreset(25, 'focus');
              } else if (key == '50') {
                notifier.setPreset(50, 'focus');
              } else if (key == '5') {
                notifier.setPreset(5, 'short_break');
              } else if (key == '15') {
                notifier.setPreset(15, 'long_break');
              } else {
                _showCustomMinutesDialog(context, notifier);
              }
            },
          ),
          const SizedBox(height: 20),

          // Linked target banner (Task or Topic) with working remove button
          if (timerState.linkedTopicTitle != null || timerState.linkedTaskTitle != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    timerState.linkedTopicTitle != null ? Icons.school_rounded : Icons.task_alt_rounded,
                    size: 14,
                    color: primary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      timerState.linkedTopicTitle ?? timerState.linkedTaskTitle ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      notifier.unlinkTask();
                      notifier.unlinkTopic();
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(Icons.close_rounded, size: 16, color: primary),
                    ),
                  ),
                ],
              ),
            ),

          // Cosmic Circular Countdown Ring (tap to set custom duration when not running)
          GestureDetector(
            onTap: (!timerState.isRunning && !timerState.isPaused)
                ? () => _showCustomMinutesDialog(context, notifier)
                : null,
            child: CosmicProgressRing(
              progress: 1.0 - timerState.progress,
              size: 200,
              strokeWidth: 10,
              gradientColors: [AppColors.cosmicIndigoGlow, themeColor],
              center: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    timerState.formattedTime,
                    style: TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                      color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                    ),
                  ),
                  Text(
                    timerState.isPaused
                        ? 'PAUSED'
                        : timerState.sessionType.replaceAll('_', ' ').toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                      color: themeColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Controls Row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.outlined(
                onPressed: notifier.reset,
                icon: const Icon(Icons.refresh_rounded, size: 20),
                tooltip: 'Reset',
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.lightBorder,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              FilledButton.icon(
                onPressed: () {
                  if (timerState.isRunning && !timerState.isPaused) {
                    notifier.pause();
                  } else {
                    notifier.start();
                  }
                },
                icon: Icon(
                  timerState.isRunning && !timerState.isPaused ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 22,
                ),
                label: Text(
                  timerState.isRunning && !timerState.isPaused
                      ? 'Pause'
                      : (timerState.isPaused ? 'Resume' : 'Start Focus'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: themeColor,
                  foregroundColor: onPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
              const SizedBox(width: 16),
              IconButton.outlined(
                onPressed: () async {
                  final saved = await notifier.completeSession();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          saved
                              ? 'Focus session recorded!'
                              : 'Start the timer first before completing.',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.check_rounded, size: 20, color: AppColors.success),
                tooltip: 'Complete & Log Elapsed Time',
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: isDark ? Colors.white.withValues(alpha: 0.12) : AppColors.lightBorder,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
