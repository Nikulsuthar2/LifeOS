import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:life_os/core/database/app_database.dart';
import 'package:life_os/core/theme/app_colors.dart';
import 'package:life_os/core/theme/app_theme.dart';
import 'package:life_os/features/today/providers/today_provider.dart';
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
    final fontBytes = await File('assets/fonts/PlusJakartaSans-Variable.ttf').readAsBytes();
    final loader = FontLoader('PlusJakartaSans')
      ..addFont(Future.value(ByteData.sublistView(fontBytes)));
    await loader.load();
  });

  Future<void> seedDeterministicToday() async {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    const fixedIso = '2026-12-21T09:00:00.000Z';

    final db = await AppDatabase.instance.database;
    await db.delete('subtasks');
    await db.delete('tasks');
    await db.delete('habit_logs');
    await db.delete('habits');
    await db.delete('routines_24h');
    await db.delete('health_water_logs');
    await db.delete('health_sleep_logs');

    await db.insert('routines_24h', {
      'id': 'g-rb-1',
      'title': 'Deep Work Block',
      'start_time': '09:00',
      'end_time': '12:00',
      'category': 'Work',
      'days_of_week': 'all',
      'is_active': 1,
    });

    await db.insert('tasks', {
      'id': 'g-t-1',
      'title': 'Design system review',
      'status': 'completed',
      'priority': 'high',
      'due_date': todayStr,
      'scheduled_time': '09:30',
      'created_at': fixedIso,
      'updated_at': fixedIso,
    });
    await db.insert('tasks', {
      'id': 'g-t-2',
      'title': 'Ship Today screen',
      'status': 'todo',
      'priority': 'high',
      'due_date': todayStr,
      'scheduled_time': '10:30',
      'created_at': fixedIso,
      'updated_at': fixedIso,
    });
    await db.insert('tasks', {
      'id': 'g-t-3',
      'title': 'Order groceries',
      'status': 'todo',
      'priority': 'low',
      'due_date': todayStr,
      'created_at': fixedIso,
      'updated_at': fixedIso,
    });

    await db.insert('habits', {
      'id': 'g-h-1',
      'title': 'Read 20 pages',
      'category': 'Learning',
      'start_date': todayStr,
      'time_of_day': 'evening',
      'days_of_week': '[1,2,3,4,5,6,7]',
      'is_archived': 0,
      'created_at': fixedIso,
    });

    await db.insert('health_water_logs', {
      'id': 'water-$todayStr',
      'date_str': todayStr,
      'glasses_drank': 4,
      'target_glasses': 8,
      'updated_at': fixedIso,
    });
    await db.insert('health_sleep_logs', {
      'id': 'g-s-1',
      'date_str': todayStr,
      'bed_time': '23:00',
      'wake_time': '06:30',
      'duration_minutes': 450,
      'quality_rating': 4,
      'created_at': fixedIso,
    });
  }

  test('Every AppCategory token has a distinct muted color', () {
    final colors = AppCategory.values.map((c) => c.color.toARGB32()).toSet();
    expect(colors.length, AppCategory.values.length);
  });

  for (final size in const [Size(360, 800), Size(412, 915)]) {
    testWidgets(
      'TodayScreen golden ${size.width.toInt()}x${size.height.toInt()}',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.runAsync(seedDeterministicToday);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              todayNowProvider.overrideWithValue(DateTime(2026, 12, 21, 10, 0)),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.darkTheme,
              home: const TodayScreen(),
            ),
          ),
        );

        await _pumpUntilFound(tester, find.text('Read 20 pages'));
        await tester.pump(const Duration(milliseconds: 300));

        await expectLater(
          find.byType(TodayScreen),
          matchesGoldenFile('goldens/today_${size.width.toInt()}x${size.height.toInt()}.png'),
        );
      },
    );
  }
}
