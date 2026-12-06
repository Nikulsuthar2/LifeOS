import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/focus_session.dart';
import '../repositories/focus_repository.dart';

final focusRepositoryProvider = Provider<FocusRepository>((ref) {
  return FocusRepository();
});

final todayFocusMinutesProvider = FutureProvider<int>((ref) async {
  final repo = ref.watch(focusRepositoryProvider);
  return await repo.getTodayFocusMinutes();
});

final weeklyFocusTrendProvider = FutureProvider<List<DailyFocusMetric>>((ref) async {
  final repo = ref.watch(focusRepositoryProvider);
  return await repo.getWeeklyFocusTrend();
});

final recentSessionsProvider = FutureProvider<List<FocusSession>>((ref) async {
  final repo = ref.watch(focusRepositoryProvider);
  return await repo.getRecentSessions();
});

class FocusTimerState {
  final bool isRunning;
  final bool isPaused;
  final int totalSeconds;
  final int remainingSeconds;
  final String sessionType; // 'focus', 'short_break', 'long_break'
  final String? linkedTaskId;
  final String? linkedTaskTitle;
  final String? linkedTopicId;
  final String? linkedTopicTitle;

  FocusTimerState({
    this.isRunning = false,
    this.isPaused = false,
    this.totalSeconds = 25 * 60,
    this.remainingSeconds = 25 * 60,
    this.sessionType = 'focus',
    this.linkedTaskId,
    this.linkedTaskTitle,
    this.linkedTopicId,
    this.linkedTopicTitle,
  });

  double get progress => totalSeconds > 0 ? (totalSeconds - remainingSeconds) / totalSeconds : 0.0;

  String get formattedTime {
    final mins = remainingSeconds ~/ 60;
    final secs = remainingSeconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  FocusTimerState copyWith({
    bool? isRunning,
    bool? isPaused,
    int? totalSeconds,
    int? remainingSeconds,
    String? sessionType,
    String? linkedTaskId,
    bool clearLinkedTask = false,
    String? linkedTaskTitle,
    String? linkedTopicId,
    bool clearLinkedTopic = false,
    String? linkedTopicTitle,
  }) {
    return FocusTimerState(
      isRunning: isRunning ?? this.isRunning,
      isPaused: isPaused ?? this.isPaused,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      sessionType: sessionType ?? this.sessionType,
      linkedTaskId: clearLinkedTask ? null : (linkedTaskId ?? this.linkedTaskId),
      linkedTaskTitle: clearLinkedTask ? null : (linkedTaskTitle ?? this.linkedTaskTitle),
      linkedTopicId: clearLinkedTopic ? null : (linkedTopicId ?? this.linkedTopicId),
      linkedTopicTitle: clearLinkedTopic ? null : (linkedTopicTitle ?? this.linkedTopicTitle),
    );
  }
}

class FocusTimerNotifier extends Notifier<FocusTimerState> {
  Timer? _timer;

  @override
  FocusTimerState build() {
    ref.onDispose(() {
      _timer?.cancel();
    });
    return FocusTimerState();
  }

  void setPreset(int minutes, String sessionType) {
    _timer?.cancel();
    final safeMins = minutes.clamp(1, 180);
    state = state.copyWith(
      isRunning: false,
      isPaused: false,
      totalSeconds: safeMins * 60,
      remainingSeconds: safeMins * 60,
      sessionType: sessionType,
    );
  }

  void linkTask(String? id, String? title) {
    if (id == null) {
      state = state.copyWith(clearLinkedTask: true);
    } else {
      state = state.copyWith(linkedTaskId: id, linkedTaskTitle: title);
    }
  }

  void unlinkTask() {
    state = state.copyWith(clearLinkedTask: true);
  }

  void linkTopic(String? id, String? title) {
    if (id == null) {
      state = state.copyWith(clearLinkedTopic: true);
    } else {
      state = state.copyWith(linkedTopicId: id, linkedTopicTitle: title);
    }
  }

  void unlinkTopic() {
    state = state.copyWith(clearLinkedTopic: true);
  }

  void start() {
    if (state.isRunning && !state.isPaused) return;

    state = state.copyWith(isRunning: true, isPaused: false);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (state.remainingSeconds > 0) {
        state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
      } else {
        completeSession();
      }
    });
  }

  void startTimer() => start();

  void pause() {
    _timer?.cancel();
    state = state.copyWith(isRunning: false, isPaused: true);
  }

  void reset() {
    _timer?.cancel();
    state = state.copyWith(
      isRunning: false,
      isPaused: false,
      remainingSeconds: state.totalSeconds,
    );
  }

  Future<bool> completeSession() async {
    _timer?.cancel();
    final elapsedSeconds = state.totalSeconds - state.remainingSeconds;
    if (elapsedSeconds <= 0) {
      state = state.copyWith(isRunning: false, isPaused: false);
      return false;
    }

    String title = 'Focus Session';
    if (state.linkedTopicTitle != null) {
      title = 'Study: ${state.linkedTopicTitle}';
    } else if (state.linkedTaskTitle != null) {
      title = state.linkedTaskTitle!;
    } else if (state.sessionType == 'short_break') {
      title = 'Short Break';
    } else if (state.sessionType == 'long_break') {
      title = 'Long Break';
    }

    final session = FocusSession(
      id: '',
      title: title,
      taskId: state.linkedTaskId,
      topicId: state.linkedTopicId,
      startedAt: DateTime.now().subtract(Duration(seconds: elapsedSeconds)),
      endedAt: DateTime.now(),
      durationSeconds: elapsedSeconds,
      sessionType: state.sessionType,
      isCompleted: true,
    );

    final repo = ref.read(focusRepositoryProvider);
    await repo.saveFocusSession(session);

    ref.invalidate(todayFocusMinutesProvider);
    ref.invalidate(weeklyFocusTrendProvider);
    ref.invalidate(recentSessionsProvider);

    state = state.copyWith(
      isRunning: false,
      isPaused: false,
      remainingSeconds: state.totalSeconds,
    );
    return true;
  }
}

final focusTimerProvider = NotifierProvider<FocusTimerNotifier, FocusTimerState>(FocusTimerNotifier.new);
