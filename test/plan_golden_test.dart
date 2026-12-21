import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_os/core/database/app_database.dart';
import 'package:life_os/core/theme/app_theme.dart';
import 'package:life_os/features/plan/screens/plan_screen.dart';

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

  Future<void> seedDeterministicPlan() async {
    const fixedIso = '2026-12-21T09:00:00.000Z';
    final db = await AppDatabase.instance.database;

    await db.delete('subtasks');
    await db.delete('tasks');
    await db.delete('project_features');
    await db.delete('projects');
    await db.delete('milestones');
    await db.delete('goals');
    await db.delete('lessons');
    await db.delete('topic_resources');
    await db.delete('topics');
    await db.delete('roadmap_stages');
    await db.delete('roadmaps');
    await db.delete('polymath_skills');

    await db.insert('goals', {
      'id': 'pg-1',
      'title': 'Master AI Systems',
      'category': 'Career',
      'status': 'active',
      'skill_tags': '["AI/ML","Systems"]',
      'created_at': fixedIso,
    });
    await db.insert('milestones', {
      'id': 'pm-1',
      'goal_id': 'pg-1',
      'title': 'Ship RAG Engine',
      'is_completed': 1,
    });
    await db.insert('tasks', {
      'id': 'pt-1',
      'title': 'Benchmark latency',
      'status': 'todo',
      'priority': 'high',
      'goal_id': 'pg-1',
      'created_at': fixedIso,
      'updated_at': fixedIso,
    });
    await db.insert('roadmaps', {
      'id': 'pr-1',
      'title': 'ML Foundations',
      'category': 'AI/ML',
      'skill_tags': '["Python"]',
      'status': 'active',
      'created_at': fixedIso,
    });
  }

  for (final size in const [Size(360, 800), Size(412, 915)]) {
    testWidgets(
      'PlanScreen golden ${size.width.toInt()}x${size.height.toInt()}',
      timeout: const Timeout(Duration(seconds: 20)),
      (WidgetTester tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.runAsync(seedDeterministicPlan);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.darkTheme,
              home: const PlanScreen(),
            ),
          ),
        );

        await _pumpUntilFound(tester, find.text('Master AI Systems'));
        await tester.pump(const Duration(milliseconds: 300));

        await expectLater(
          find.byType(PlanScreen),
          matchesGoldenFile('goldens/plan_${size.width.toInt()}x${size.height.toInt()}.png'),
        );
      },
    );
  }
}
