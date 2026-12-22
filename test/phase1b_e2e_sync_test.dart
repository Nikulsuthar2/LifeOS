import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_os/core/database/app_database.dart';
import 'package:life_os/core/providers/lifeos_sync.dart';
import 'package:life_os/features/gamification/providers/gamification_provider.dart';
import 'package:life_os/shared/shell/main_navigation_shell.dart';

Future<void> _pumpAsync(WidgetTester tester, {int cycles = 5}) async {
  for (int i = 0; i < cycles; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder, {int maxCycles = 30}) async {
  for (int i = 0; i < maxCycles; i++) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUpAll(() async {
    await AppDatabase.instance.initForTest();
  });

  testWidgets(
    'Capture task -> appears in Today -> completing it updates Today ring, Plan goal count, and Daily Life Score',
    timeout: const Timeout(Duration(seconds: 25)),
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.runAsync(() async {
        final db = await AppDatabase.instance.database;

        // Clear tasks, habits & routine for deterministic counts, keep 1 goal for Plan link
        await db.delete('subtasks');
        await db.delete('tasks');
        await db.delete('habit_logs');
        await db.delete('habits');
        await db.delete('routines_24h');
        await db.delete('milestones');
        await db.delete('goals');

        await db.insert('goals', {
          'id': 'e2e-goal-1',
          'title': 'Ship LifeOS v2',
          'description': 'Unified productivity',
          'category': 'Career',
          'status': 'active',
          'skill_tags': '[]',
          'created_at': DateTime.now().toIso8601String(),
        });
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: MainNavigationShell(),
          ),
        ),
      );
      await _pumpUntilFound(
        tester,
        find.descendant(
          of: find.byKey(const Key('today_progress_ring')),
          matching: find.text('Tasks 0/0'),
        ),
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MainNavigationShell)),
      );

      // Initial state: Tasks 0/0 on Today stats, initial Daily Life Score
      expect(
        find.descendant(
          of: find.byKey(const Key('today_progress_ring')),
          matching: find.text('Tasks 0/0'),
        ),
        findsOneWidget,
      );
      final initialScore = await tester.runAsync(
        () => container.read(dailyLifeScoreProvider.future),
      );

      // 1. Open UnifiedCaptureSheet via center + button
      await tester.tap(find.byKey(const Key('center_capture_button')));
      await _pumpUntilFound(tester, find.byKey(const Key('capture_title_field')));
      await _pumpAsync(tester, cycles: 5); // Wait for bottom sheet slide-up animation

      // 2. Enter title & link to Goal 'Ship LifeOS v2'
      await tester.enterText(find.byKey(const Key('capture_title_field')), 'E2E Synced Task');
      await tester.ensureVisible(find.byKey(const Key('capture_goal_dropdown')));
      await tester.tap(find.byKey(const Key('capture_goal_dropdown')));
      await _pumpUntilFound(tester, find.text('Ship LifeOS v2'));
      await tester.tap(find.text('Ship LifeOS v2').last);
      await _pumpAsync(tester, cycles: 3);

      // 3. Save task
      await tester.ensureVisible(find.byKey(const Key('capture_save_button')));
      await tester.tap(find.byKey(const Key('capture_save_button')));
      await _pumpUntilFound(tester, find.text('E2E Synced Task'));

      // 4. Verify task appears in Today and ring updated to 0/1
      expect(find.text('E2E Synced Task'), findsOneWidget);
      await _pumpUntilFound(
        tester,
        find.descendant(
          of: find.byKey(const Key('today_progress_ring')),
          matching: find.text('Tasks 0/1'),
        ),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('today_progress_ring')),
          matching: find.text('Tasks 0/1'),
        ),
        findsOneWidget,
      );

      // Check Plan tab shows 0/1 on the linked Goal
      await tester.tap(find.text('Plan'));
      await _pumpUntilFound(
        tester,
        find.descendant(
          of: find.byKey(const Key('plan_goal_card_e2e-goal-1')),
          matching: find.text('0/1'),
        ),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('plan_goal_card_e2e-goal-1')),
          matching: find.text('0/1'),
        ),
        findsOneWidget,
      );

      // 5. Switch back to Today and complete the task
      await tester.tap(find.text('Today').first);
      await _pumpAsync(tester, cycles: 3);

      final taskId = await tester.runAsync(() async {
        final db = await AppDatabase.instance.database;
        final rows = await db.query('tasks', where: 'title = ?', whereArgs: ['E2E Synced Task']);
        return rows.single['id'] as String;
      });

      await tester.ensureVisible(find.byKey(Key('task_toggle_$taskId')));
      await tester.tap(find.byKey(Key('task_toggle_$taskId')));
      await _pumpUntilFound(
        tester,
        find.descendant(
          of: find.byKey(const Key('today_progress_ring')),
          matching: find.text('Tasks 1/1'),
        ),
      );

      // 6. Assert all three counts updated:
      // (a) Today progress stats show Tasks 1/1
      expect(
        find.descendant(
          of: find.byKey(const Key('today_progress_ring')),
          matching: find.text('Tasks 1/1'),
        ),
        findsOneWidget,
      );
      expect(container.read(todayUnifiedProgressProvider).completed, 1);
      expect(container.read(todayUnifiedProgressProvider).total, 1);

      // (b) Daily Life Score increased
      final updatedScore = await tester.runAsync(
        () => container.read(dailyLifeScoreProvider.future),
      );
      expect(updatedScore, greaterThan(initialScore!));

      // (c) Plan goal count shows 1/1
      await tester.tap(find.text('Plan'));
      await _pumpUntilFound(
        tester,
        find.descendant(
          of: find.byKey(const Key('plan_goal_card_e2e-goal-1')),
          matching: find.text('1/1'),
        ),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('plan_goal_card_e2e-goal-1')),
          matching: find.text('1/1'),
        ),
        findsOneWidget,
      );
    },
  );
}
