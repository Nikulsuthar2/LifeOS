import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:life_os/core/database/app_database.dart';
import 'package:life_os/features/gamification/providers/gamification_provider.dart';
import 'package:life_os/features/today/screens/today_screen.dart';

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
    'TodayScreen renders routine bands with nested tasks and standalone tasks in chronological order',
    timeout: const Timeout(Duration(seconds: 20)),
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final nowIso = DateTime.now().toIso8601String();

      await tester.runAsync(() async {
        final db = await AppDatabase.instance.database;
        await db.delete('subtasks');
        await db.delete('tasks');
        await db.delete('habit_logs');
        await db.delete('habits');
        await db.delete('routines_24h');

        await db.insert('routines_24h', {
          'id': 'rb-morning',
          'title': 'Morning Routine',
          'start_time': '07:00',
          'end_time': '08:30',
          'category': 'Morning',
          'days_of_week': 'all',
          'is_active': 1,
        });
        await db.insert('routines_24h', {
          'id': 'rb-deep',
          'title': 'Deep Work Band',
          'start_time': '14:00',
          'end_time': '17:00',
          'category': 'Deep Work',
          'days_of_week': 'all',
          'is_active': 1,
        });

        await db.insert('tasks', {
          'id': 't-standup',
          'title': '10AM Standup',
          'status': 'todo',
          'priority': 'medium',
          'due_date': todayStr,
          'scheduled_time': '10:00',
          'created_at': nowIso,
          'updated_at': nowIso,
        });
        await db.insert('tasks', {
          'id': 't-nested',
          'title': '230PM Code Review',
          'status': 'todo',
          'priority': 'high',
          'due_date': todayStr,
          'scheduled_time': '14:30',
          'created_at': nowIso,
          'updated_at': nowIso,
        });
        await db.insert('tasks', {
          'id': 't-anytime',
          'title': 'Anytime Errand',
          'status': 'todo',
          'priority': 'low',
          'due_date': todayStr,
          'created_at': nowIso,
          'updated_at': nowIso,
        });
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: TodayScreen()),
        ),
      );
      await _pumpUntilFound(tester, find.text('Anytime Errand'));

      // Expand any collapsed period sections so all timed items are visible for order assertion
      for (final period in ['Morning', 'Afternoon', 'Evening', 'Night']) {
        final toggle = find.byKey(Key('today_period_toggle_$period'));
        if (toggle.evaluate().isNotEmpty &&
            find.text('Morning Routine').evaluate().isEmpty &&
            period == 'Morning') {
          await tester.tap(toggle);
          await _pumpUntilFound(tester, find.text('Morning Routine'));
        }
        if (toggle.evaluate().isNotEmpty &&
            find.text('Deep Work Band').evaluate().isEmpty &&
            period == 'Afternoon') {
          await tester.tap(toggle);
          await _pumpUntilFound(tester, find.text('Deep Work Band'));
        }
      }

      final yMorning = tester.getTopLeft(find.text('Morning Routine')).dy;
      final yStandup = tester.getTopLeft(find.text('10AM Standup')).dy;
      final yDeep = tester.getTopLeft(find.text('Deep Work Band')).dy;
      final yNested = tester.getTopLeft(find.text('230PM Code Review')).dy;
      final yAnytime = tester.getTopLeft(find.text('Anytime Errand')).dy;

      expect(yMorning, lessThan(yStandup));
      expect(yStandup, lessThan(yDeep));
      expect(yDeep, lessThan(yNested));
      expect(yNested, lessThan(yAnytime));
    },
  );

  testWidgets(
    'Completing a habit in Today updates progress ring and Daily Life Score',
    timeout: const Timeout(Duration(seconds: 20)),
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final nowIso = DateTime.now().toIso8601String();

      await tester.runAsync(() async {
        final db = await AppDatabase.instance.database;
        await db.delete('subtasks');
        await db.delete('tasks');
        await db.delete('habit_logs');
        await db.delete('habits');
        await db.delete('routines_24h');

        await db.insert('habits', {
          'id': 'h-p2-1',
          'title': 'Read 20 mins',
          'category': 'Learning',
          'start_date': todayStr,
          'days_of_week': '[1,2,3,4,5,6,7]',
          'is_archived': 0,
          'created_at': nowIso,
        });
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: TodayScreen()),
        ),
      );
      await _pumpUntilFound(tester, find.text('Read 20 mins'));
      await _pumpUntilFound(
        tester,
        find.descendant(
          of: find.byKey(const Key('today_progress_ring')),
          matching: find.text('Habits 0/1'),
        ),
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(TodayScreen)),
      );
      final initialScore = await tester.runAsync(
        () => container.read(dailyLifeScoreProvider.future),
      );

      await tester.ensureVisible(find.byKey(const Key('habit_toggle_h-p2-1')));
      await tester.tap(find.byKey(const Key('habit_toggle_h-p2-1')));

      await _pumpUntilFound(
        tester,
        find.descendant(
          of: find.byKey(const Key('today_progress_ring')),
          matching: find.text('Habits 1/1'),
        ),
      );

      expect(
        find.descendant(
          of: find.byKey(const Key('today_progress_ring')),
          matching: find.text('Habits 1/1'),
        ),
        findsOneWidget,
      );

      final updatedScore = await tester.runAsync(
        () => container.read(dailyLifeScoreProvider.future),
      );
      expect(updatedScore, greaterThan(initialScore!));
    },
  );

  testWidgets(
    'Now card reads live Health water & sleep logs and +1 water updates SQLite',
    timeout: const Timeout(Duration(seconds: 20)),
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final nowIso = DateTime.now().toIso8601String();

      await tester.runAsync(() async {
        final db = await AppDatabase.instance.database;
        await db.delete('health_water_logs');
        await db.delete('health_sleep_logs');

        await db.insert('health_water_logs', {
          'id': 'water-$todayStr',
          'date_str': todayStr,
          'glasses_drank': 2,
          'target_glasses': 8,
          'updated_at': nowIso,
        });
        await db.insert('health_sleep_logs', {
          'id': 's-p2-1',
          'date_str': todayStr,
          'bed_time': '23:00',
          'wake_time': '06:30',
          'duration_minutes': 450,
          'quality_rating': 4,
          'created_at': nowIso,
        });
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: TodayScreen()),
        ),
      );
      await _pumpUntilFound(tester, find.text('Water 2/8 · +1'));
      await _pumpUntilFound(tester, find.text('7h 30m sleep'));

      expect(find.text('Water 2/8 · +1'), findsOneWidget);
      expect(find.text('7h 30m sleep'), findsOneWidget);

      await tester.tap(find.byKey(const Key('today_water_pill')));
      await _pumpUntilFound(tester, find.text('Water 3/8 · +1'));
      expect(find.text('Water 3/8 · +1'), findsOneWidget);

      final glasses = await tester.runAsync(() async {
        final db = await AppDatabase.instance.database;
        final rows = await db.query(
          'health_water_logs',
          where: 'date_str = ?',
          whereArgs: [todayStr],
        );
        return rows.single['glasses_drank'] as int;
      });
      expect(glasses, 3);
    },
  );
}
