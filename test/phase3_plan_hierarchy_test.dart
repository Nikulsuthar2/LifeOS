import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_os/core/database/app_database.dart';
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
  });

  testWidgets(
    'PlanScreen renders nested Goal -> Milestone -> Project -> Roadmap -> Task and updates progress on task toggle',
    timeout: const Timeout(Duration(seconds: 20)),
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final nowIso = DateTime.now().toIso8601String();

      await tester.runAsync(() async {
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
          'id': 'g-ai',
          'title': 'Become AI Architect',
          'category': 'Career',
          'status': 'active',
          'skill_tags': '["AI/ML","Systems"]',
          'created_at': nowIso,
        });
        await db.insert('goals', {
          'id': 'g-fit',
          'title': 'Run Marathon',
          'category': 'Health',
          'status': 'active',
          'skill_tags': '["Fitness"]',
          'created_at': nowIso,
        });

        await db.insert('milestones', {
          'id': 'm-ai-1',
          'goal_id': 'g-ai',
          'title': 'Ship Production RAG',
          'is_completed': 0,
        });

        await db.insert('projects', {
          'id': 'p-ai-1',
          'title': 'LifeOS Agent Core',
          'goal_id': 'g-ai',
          'status': 'active',
          'created_at': nowIso,
        });

        await db.insert('roadmaps', {
          'id': 'r-ai-1',
          'title': 'Transformers & Evals',
          'category': 'AI/ML',
          'goal_id': 'g-ai',
          'skill_tags': '["Python"]',
          'status': 'active',
          'created_at': nowIso,
        });

        await db.insert('tasks', {
          'id': 't-ai-1',
          'title': 'Benchmark embeddings',
          'status': 'todo',
          'priority': 'high',
          'project_id': 'p-ai-1',
          'created_at': nowIso,
          'updated_at': nowIso,
        });
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: PlanScreen()),
        ),
      );
      await _pumpUntilFound(tester, find.text('Become AI Architect'));

      // Initial count: 1 milestone + 1 project-linked task = 0/2
      expect(
        find.descendant(
          of: find.byKey(const Key('plan_goal_card_g-ai')),
          matching: find.text('0/2'),
        ),
        findsOneWidget,
      );

      // Expand Goal card to see nested Milestone, Project, Roadmap, and Task
      await tester.tap(find.byKey(const Key('plan_goal_card_g-ai')));
      await _pumpUntilFound(tester, find.text('Benchmark embeddings'));

      final goalCard = find.byKey(const Key('plan_goal_card_g-ai'));
      expect(find.descendant(of: goalCard, matching: find.text('Ship Production RAG')), findsOneWidget);
      expect(find.descendant(of: goalCard, matching: find.text('LifeOS Agent Core')), findsOneWidget);
      expect(find.descendant(of: goalCard, matching: find.text('Transformers & Evals')), findsOneWidget);
      expect(find.descendant(of: goalCard, matching: find.text('Benchmark embeddings')), findsOneWidget);

      // Complete linked task inside Plan -> count updates 0/2 -> 1/2
      await tester.ensureVisible(find.byKey(const Key('plan_task_toggle_t-ai-1')));
      await tester.tap(find.byKey(const Key('plan_task_toggle_t-ai-1')));
      await _pumpUntilFound(
        tester,
        find.descendant(
          of: find.byKey(const Key('plan_goal_card_g-ai')),
          matching: find.text('1/2'),
        ),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('plan_goal_card_g-ai')),
          matching: find.text('1/2'),
        ),
        findsOneWidget,
      );

      // Filter by Skill Tag 'AI/ML'
      await tester.drag(find.byType(ListView).first, const Offset(0, 400));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('plan_skill_AI/ML')));
      await tester.tap(find.byKey(const Key('plan_skill_AI/ML')));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Become AI Architect'), findsOneWidget);
      expect(find.text('Run Marathon'), findsNothing);

      // Reset skill filter
      await tester.ensureVisible(find.byKey(const Key('plan_skill_all')));
      await tester.tap(find.byKey(const Key('plan_skill_all')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Run Marathon'), findsOneWidget);
    },
  );
}
