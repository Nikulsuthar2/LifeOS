import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:life_os/core/database/app_database.dart';
import 'package:life_os/features/analytics/screens/analytics_screen.dart';
import 'package:life_os/features/gamification/repositories/gamification_repository.dart';
import 'package:life_os/features/gamification/screens/gamification_screen.dart';
import 'package:life_os/features/health/screens/health_screen.dart';
import 'package:life_os/features/settings/screens/settings_screen.dart';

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
    'HealthScreen shows Today hydration, Weekly Summary, and +1 water updates SQLite',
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
          'id': 's-p5-1',
          'date_str': todayStr,
          'bed_time': '23:00',
          'wake_time': '07:00',
          'duration_minutes': 480,
          'quality_rating': 5,
          'created_at': nowIso,
        });
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: HealthScreen()),
        ),
      );
      await _pumpUntilFound(tester, find.text('2 / 8 glasses'));

      expect(find.byKey(const Key('health_weekly_summary')), findsOneWidget);
      expect(find.text('8h 0m'), findsOneWidget);

      await tester.tap(find.byKey(const Key('health_water_add_btn')));
      await _pumpUntilFound(tester, find.text('3 / 8 glasses'));
      expect(find.text('3 / 8 glasses'), findsOneWidget);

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

  testWidgets(
    'SettingsScreen surfaces Life Score, XP & Badges entry point',
    timeout: const Timeout(Duration(seconds: 20)),
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: SettingsScreen()),
        ),
      );
      await _pumpUntilFound(tester, find.byKey(const Key('settings_gamification_tile')));

      expect(find.text('Life Score, XP & Badges'), findsOneWidget);
    },
  );

  testWidgets(
    'AnalyticsScreen renders unified Life Analytics overview and domains',
    timeout: const Timeout(Duration(seconds: 20)),
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: AnalyticsScreen()),
        ),
      );
      await _pumpUntilFound(tester, find.text('Focus Trend (7 Days)'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Life Analytics'), findsOneWidget);
      expect(find.text("Today's Execution"), findsOneWidget);
      expect(find.text('Focus Trend (7 Days)'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Tasks & Priorities'), 200);
      expect(find.text('Tasks & Priorities'), findsOneWidget);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump(const Duration(seconds: 11));
    },
  );

  test('AppDatabase.wipeAllData clears all user tables and resets XP to Lv 1', () async {
    final db = await AppDatabase.instance.database;
    await db.insert('notes', {
      'id': 'wipe-note-1',
      'title': 'Temp Note',
      'content': 'Will be wiped',
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });

    await AppDatabase.instance.wipeAllData();

    final notes = await db.query('notes');
    final tasks = await db.query('tasks');
    final profile = (await db.query('gamification_profile')).single;
    expect(notes, isEmpty);
    expect(tasks, isEmpty);
    expect(profile['total_xp'], 0);
    expect(profile['level'], 1);
  });

  test('GamificationRepository.adjustXp and deleteXpLog update total XP and level', () async {
    await AppDatabase.instance.wipeAllData();
    final repo = GamificationRepository();

    final afterAdd = await repo.adjustXp(120, 'Bonus milestone');
    expect(afterAdd.totalXp, 120);
    expect(afterAdd.currentLevel, 2);

    final afterDeduct = await repo.adjustXp(-30, 'Fix mistake');
    expect(afterDeduct.totalXp, 90);
    expect(afterDeduct.currentLevel, 1);

    final logs = await repo.getXpLogs();
    final bonusLog = logs.firstWhere((l) => l.reason == 'Bonus milestone');
    final afterRevert = await repo.deleteXpLog(bonusLog.id);
    expect(afterRevert.totalXp, 0);
    expect(afterRevert.currentLevel, 1);
  });

  testWidgets(
    'GamificationScreen renders XP explanation and Adjust XP action',
    timeout: const Timeout(Duration(seconds: 20)),
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: GamificationScreen()),
        ),
      );
      await _pumpUntilFound(tester, find.text('How XP & Life Score Work'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('gamification_adjust_xp_btn')), findsOneWidget);
    },
  );

  test('AppDatabase.seedRandomTestData populates all major LifeOS tables', () async {
    await AppDatabase.instance.wipeAllData();
    await AppDatabase.instance.seedRandomTestData(randomSeed: 42);

    final db = await AppDatabase.instance.database;
    expect((await db.query('goals')).length, 1);
    expect((await db.query('tasks')).length, 5);
    expect((await db.query('habits')).length, 3);
    expect((await db.query('hub_items')).length, 5);
    expect((await db.query('health_water_logs')).length, 7);
    expect((await db.query('focus_sessions')).length, 7);
    expect((await db.query('gamification_xp_logs')).length, 10);
  });
}
