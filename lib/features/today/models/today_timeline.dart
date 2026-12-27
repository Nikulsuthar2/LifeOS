import '../../../core/models/routine.dart';
import '../../../core/models/task.dart';
import '../../../core/utils/time_utils.dart';
import '../../track/habits/repositories/habit_repository.dart';

/// Parses "HH:mm" (24h) or "h:mm AM/PM" into minutes since midnight (0..1439). Returns null if invalid.
int? parseMinutesOfDay(String? hhmm) {
  if (hhmm == null || hhmm.trim().isEmpty) return null;
  final raw = hhmm.trim().toUpperCase();
  final isPm = raw.endsWith('PM');
  final isAm = raw.endsWith('AM');
  final cleaned = raw.replaceAll(RegExp(r'\s*(AM|PM)$'), '').trim();
  final parts = cleaned.split(':');
  if (parts.length < 2) return null;
  var h = int.tryParse(parts[0].trim());
  final m = int.tryParse(parts[1].trim());
  if (h == null || m == null || m < 0 || m > 59) return null;
  if (isPm || isAm) {
    if (h < 1 || h > 12) return null;
    if (isAm && h == 12) h = 0;
    if (isPm && h != 12) h += 12;
  } else if (h < 0 || h > 23) {
    return null;
  }
  return h * 60 + m;
}

/// Base class for entries on Today's chronological timeline.
sealed class TodayTimelineEntry {
  int get sortMinutes;
}

/// A 24-hour Routine time band with any tasks scheduled inside its window.
class RoutineBandEntry extends TodayTimelineEntry {
  final RoutineBlock block;
  final List<TaskItem> nestedTasks;
  @override
  final int sortMinutes;

  RoutineBandEntry({
    required this.block,
    required this.nestedTasks,
    required this.sortMinutes,
  });
}

/// A scheduled task that does not sit inside any Routine block.
class ScheduledTaskEntry extends TodayTimelineEntry {
  final TaskItem task;
  @override
  final int sortMinutes;

  ScheduledTaskEntry({
    required this.task,
    required this.sortMinutes,
  });
}

class TodayTimelineResult {
  final List<TodayTimelineEntry> timedEntries;
  final List<TaskItem> anytimeTasks;
  final List<HabitWithStatus> habits;
  final String? nextUpLabel;

  const TodayTimelineResult({
    required this.timedEntries,
    required this.anytimeTasks,
    required this.habits,
    this.nextUpLabel,
  });
}

/// Builds a unified chronological timeline from Routine blocks, Tasks, and Habits.
TodayTimelineResult buildTodayTimeline({
  required List<RoutineBlock> routineBlocks,
  required List<TaskItem> tasks,
  required List<HabitWithStatus> habits,
  String? eisenhowerFilter,
  DateTime? now,
}) {
  final current = now ?? DateTime.now();
  final currentMinutes = current.hour * 60 + current.minute;

  // 1. Apply Eisenhower priority filter to tasks if active
  final filteredTasks = eisenhowerFilter == null
      ? tasks
      : tasks.where((t) => (t.eisenhowerQuadrant ?? '').toLowerCase() == eisenhowerFilter).toList();

  final scheduledTasks = <TaskItem>[];
  final anytimeTasks = <TaskItem>[];

  for (final task in filteredTasks) {
    final mins = parseMinutesOfDay(task.scheduledTime);
    if (mins != null && !task.isAllDay) {
      scheduledTasks.add(task);
    } else {
      anytimeTasks.add(task);
    }
  }

  // Sort scheduled tasks chronologically
  scheduledTasks.sort((a, b) {
    final ma = parseMinutesOfDay(a.scheduledTime) ?? 0;
    final mb = parseMinutesOfDay(b.scheduledTime) ?? 0;
    return ma.compareTo(mb);
  });

  // 2. Build Routine bands and nest tasks that fall inside [start, end)
  final claimedTaskIds = <String>{};
  final timedEntries = <TodayTimelineEntry>[];

  final sortedBlocks = [...routineBlocks]
    ..sort((a, b) => (parseMinutesOfDay(a.startTime) ?? 0).compareTo(parseMinutesOfDay(b.startTime) ?? 0));

  for (final block in sortedBlocks) {
    final startMin = parseMinutesOfDay(block.startTime) ?? 0;
    var endMin = parseMinutesOfDay(block.endTime) ?? (startMin + 60);
    if (endMin <= startMin) {
      endMin += 1440; // handle overnight block
    }

    final nested = <TaskItem>[];
    for (final task in scheduledTasks) {
      if (claimedTaskIds.contains(task.id)) continue;
      final tMin = parseMinutesOfDay(task.scheduledTime)!;
      if (tMin >= startMin && tMin < endMin) {
        nested.add(task);
        claimedTaskIds.add(task.id);
      }
    }

    timedEntries.add(
      RoutineBandEntry(
        block: block,
        nestedTasks: nested,
        sortMinutes: startMin,
      ),
    );
  }

  // 3. Add remaining standalone scheduled tasks
  for (final task in scheduledTasks) {
    if (claimedTaskIds.contains(task.id)) continue;
    timedEntries.add(
      ScheduledTaskEntry(
        task: task,
        sortMinutes: parseMinutesOfDay(task.scheduledTime) ?? 0,
      ),
    );
  }

  // Sort all timed entries chronologically
  timedEntries.sort((a, b) => a.sortMinutes.compareTo(b.sortMinutes));

  // 4. Determine "Next up" label for the Now card
  String? nextUpLabel;
  for (final task in scheduledTasks) {
    if (task.isCompleted) continue;
    final tMin = parseMinutesOfDay(task.scheduledTime) ?? 0;
    if (tMin >= currentMinutes) {
      nextUpLabel = '${TimeUtils.formatTo12Hour(task.scheduledTime)} · ${task.title}';
      break;
    }
  }
  if (nextUpLabel == null) {
    for (final block in sortedBlocks) {
      final bMin = parseMinutesOfDay(block.startTime) ?? 0;
      if (bMin > currentMinutes) {
        nextUpLabel = '${TimeUtils.formatTo12Hour(block.startTime)} · ${block.title}';
        break;
      }
    }
  }

  return TodayTimelineResult(
    timedEntries: timedEntries,
    anytimeTasks: anytimeTasks,
    habits: habits,
    nextUpLabel: nextUpLabel,
  );
}
