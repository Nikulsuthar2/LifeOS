import 'dart:convert';
import 'dart:math';

import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

/// Populates realistic randomized test data across every LifeOS domain so the
/// user can exercise Today, Plan, Hub, Health, Analytics, and Gamification.
class RandomTestSeeder {
  static const _uuid = Uuid();

  static Future<void> seed(DatabaseExecutor db, {int? randomSeed}) async {
    final rng = Random(randomSeed ?? DateTime.now().microsecondsSinceEpoch);
    final now = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    final nowIso = now.toIso8601String();

    String pick(List<String> list) => list[rng.nextInt(list.length)];
    String id() => _uuid.v4();

    // 1. Goal + Milestones + Project
    final goalId = id();
    final goalTitle = pick([
      'Ship LifeOS v1.0',
      'Master Applied AI Systems',
      'Build Peak Daily Energy',
      'Launch Personal Portfolio',
    ]);
    await db.insert('goals', {
      'id': goalId,
      'title': goalTitle,
      'description': 'Seeded test goal for tracking milestones and linked tasks.',
      'category': pick(['Career', 'Learning', 'Health', 'Personal']),
      'status': 'active',
      'target_date': DateFormat('yyyy-MM-dd').format(now.add(Duration(days: 21 + rng.nextInt(40)))),
      'created_at': nowIso,
    });

    final milestoneTitles = [
      'Define core architecture',
      'Complete first working prototype',
      'Polish UI & run end-to-end tests',
    ];
    for (int i = 0; i < milestoneTitles.length; i++) {
      await db.insert('milestones', {
        'id': id(),
        'goal_id': goalId,
        'title': milestoneTitles[i],
        'is_completed': i == 0 ? 1 : 0,
      });
    }

    final projectId = id();
    await db.insert('projects', {
      'id': projectId,
      'title': pick(['LifeOS Mobile', 'Shader Playground', 'API Gateway', 'Home Lab']),
      'description': 'Active project linked to $goalTitle.',
      'status': 'active',
      'color': pick(['4286352639', '4279282561', '4294290011']),
      'goal_id': goalId,
      'created_at': nowIso,
    });

    // 2. Tasks for Today (timed + anytime, mix of completed & todo)
    final taskTemplates = [
      ('Deep work sprint: core feature', '09:00', '10:30', 'urgent', 'Work', true),
      ('Review pull requests & architecture notes', '11:00', '11:45', 'high', 'Work', false),
      ('Strength / mobility session', '17:30', '18:15', 'medium', 'Health', false),
      ('Read 20 pages of systems book', '20:30', '21:15', 'low', 'Learning', false),
      ('Inbox zero & tomorrow prep', null, null, 'medium', 'Personal', false),
    ];
    for (final (title, start, _, prio, _, done) in taskTemplates) {
      final isDone = done || rng.nextInt(4) == 0;
      await db.insert('tasks', {
        'id': id(),
        'title': title,
        'description': 'Randomly seeded test task.',
        'status': isDone ? 'completed' : 'todo',
        'priority': prio,
        'due_date': todayStr,
        'scheduled_time': start,
        'estimate_minutes': 30 + rng.nextInt(3) * 15,
        'actual_minutes': isDone ? 35 : 0,
        'project_id': projectId,
        'goal_id': goalId,
        'is_all_day': start == null ? 1 : 0,
        'is_top_priority': prio == 'urgent' ? 1 : 0,
        'eisenhower_quadrant': prio == 'urgent' ? 'q1' : (prio == 'high' ? 'q2' : 'q3'),
        'created_at': nowIso,
        'updated_at': nowIso,
        'completed_at': isDone ? nowIso : null,
      });
    }

    // 3. Habits + 7-day logs
    final habitDefs = [
      ('Morning Hydration', 'Health', 'morning'),
      ('30m Deep Reading', 'Learning', 'evening'),
      ('Zero Sugar Today', 'Health', 'all'),
    ];
    for (final (title, cat, tod) in habitDefs) {
      final habitId = id();
      await db.insert('habits', {
        'id': habitId,
        'title': title,
        'description': 'Seeded habit for streak & analytics testing.',
        'category': cat,
        'tracking_type': 'boolean',
        'target_value': 1.0,
        'unit': 'times',
        'frequency': 'daily',
        'days_of_week': '[1,2,3,4,5,6,7]',
        'time_of_day': tod,
        'priority': 'medium',
        'start_date': DateFormat('yyyy-MM-dd').format(now.subtract(const Duration(days: 14))),
        'color': 4286352639,
        'created_at': nowIso,
      });

      for (int d = 0; d < 7; d++) {
        final dayStr = DateFormat('yyyy-MM-dd').format(now.subtract(Duration(days: d)));
        final completed = d == 0 ? rng.nextBool() : rng.nextInt(10) < 8;
        if (completed) {
          await db.insert('habit_logs', {
            'id': id(),
            'habit_id': habitId,
            'date_str': dayStr,
            'value': 1.0,
            'is_completed': 1,
            'status': 'completed',
          });
        }
      }
    }

    // 4. 24-Hour Routine Blocks (only if empty so we don't duplicate existing blocks)
    final existingBlocks = await db.query('routines_24h', limit: 1);
    if (existingBlocks.isEmpty) {
      final blocks = [
        ('Morning Routine & Hydration', '07:00', '08:00', 'Health', 4279282561),
        ('Deep Focus Block', '09:00', '12:00', 'Work', 4286352639),
        ('Lunch & Recharge Walk', '12:30', '13:30', 'Meals', 4294290011),
        ('Evening Wind-Down', '21:00', '22:30', 'Personal', 4287467254),
      ];
      for (final (title, start, end, cat, col) in blocks) {
        await db.insert('routines_24h', {
          'id': id(),
          'title': title,
          'start_time': start,
          'end_time': end,
          'color': col,
          'category': cat,
          'days_of_week': 'all',
          'is_active': 1,
        });
      }
    }

    // 5. Learning Roadmap
    final roadmapId = id();
    await db.insert('roadmaps', {
      'id': roadmapId,
      'title': pick(['Distributed Systems', 'Flutter Internals', 'Applied ML']),
      'description': 'Seeded learning roadmap for Plan view.',
      'category': 'Tech',
      'goal_id': goalId,
      'status': 'active',
      'created_at': nowIso,
    });
    final stageId = id();
    await db.insert('roadmap_stages', {
      'id': stageId,
      'roadmap_id': roadmapId,
      'title': 'Core Foundations',
      'position': 0,
    });
    for (int i = 0; i < 3; i++) {
      await db.insert('topics', {
        'id': id(),
        'stage_id': stageId,
        'title': ['Mental Models', 'Core Mechanics', 'Production Patterns'][i],
        'status': i == 0 ? 'completed' : 'in_progress',
        'estimated_hours': 4.0,
        'actual_minutes_spent': i == 0 ? 240 : 60,
        'position': i,
      });
    }

    // 6. Hub Items (Inbox, Active, Waiting, Vault)
    final hubSeeds = [
      ('Designing Data-Intensive Applications', 'book', 'active', 'deepFocus', 'Coding & AI', 'Ch. 4/12'),
      ('Local-First Software Essay', 'article', 'active', 'lightRecharge', 'Coding & AI', '50%'),
      ('Shaders & Raymarching Playlist', 'video', 'inbox', null, '3D & Design', ''),
      ('Build Personal Knowledge Graph', 'project', 'waitingRoom', null, 'Coding & AI', ''),
      ('Atomic Habits Summary Notes', 'book', 'vault', null, 'Philosophy', 'Done'),
    ];
    for (final (title, media, zone, energy, topic, prog) in hubSeeds) {
      await db.insert('hub_items', {
        'id': id(),
        'title': title,
        'media_type': media,
        'zone': zone,
        'energy_mode': energy,
        'topic_category': topic,
        'tags': jsonEncode(['seeded', topic.toLowerCase().replaceAll(' ', '-')]),
        'takeaway_note': 'Seeded test item in $zone.',
        'progress': prog,
        'is_completed': zone == 'vault' ? 1 : 0,
        'created_at': nowIso,
        'updated_at': nowIso,
      });
    }

    // 7. Health & Focus Logs (past 7 days + today)
    for (int d = 0; d < 7; d++) {
      final day = now.subtract(Duration(days: d));
      final dayStr = DateFormat('yyyy-MM-dd').format(day);

      await db.insert('health_water_logs', {
        'id': id(),
        'date_str': dayStr,
        'glasses_drank': 4 + rng.nextInt(5),
        'target_glasses': 8,
        'updated_at': day.toIso8601String(),
      });

      await db.insert('health_sleep_logs', {
        'id': id(),
        'date_str': dayStr,
        'bed_time': '23:${10 + rng.nextInt(40)}',
        'wake_time': '06:${30 + rng.nextInt(25)}',
        'duration_minutes': 390 + rng.nextInt(90),
        'quality_rating': 3 + rng.nextInt(3),
        'created_at': day.toIso8601String(),
      });

      await db.insert('focus_sessions', {
        'id': id(),
        'title': pick(['Deep Work', 'Code Review', 'Study Session']),
        'started_at': day.toIso8601String(),
        'ended_at': day.add(const Duration(minutes: 45)).toIso8601String(),
        'duration_seconds': (25 + rng.nextInt(50)) * 60,
        'session_type': 'focus',
        'is_completed': 1,
      });
    }

    await db.insert('health_vitals', {
      'id': id(),
      'date_str': todayStr,
      'height_cm': 175.0,
      'weight_kg': 70.0 + rng.nextInt(4) * 0.5,
      'bmi': 22.9,
      'created_at': nowIso,
    });

    await db.insert('health_workouts', {
      'id': id(),
      'title': pick(['Upper Body Strength', '5K Zone 2 Run', 'Mobility Flow']),
      'type': pick(['Strength', 'Cardio', 'Mobility']),
      'duration_minutes': 35 + rng.nextInt(25),
      'date_str': todayStr,
      'created_at': nowIso,
    });

    // 8. Notes & Journal
    await db.insert('notes', {
      'id': id(),
      'title': 'Weekly Focus Note',
      'content': 'Keep Today focused on top 2 priorities and protect morning deep work.',
      'folder': 'Work',
      'tags': jsonEncode(['focus', 'weekly']),
      'entry_type': 'note',
      'created_at': nowIso,
      'updated_at': nowIso,
    });

    await db.insert('journal_entries', {
      'id': id(),
      'date_str': todayStr,
      'mood': 'energized',
      'went_well': 'Completed morning deep work sprint.',
      'could_improve': 'Start wind-down 15 minutes earlier.',
      'lessons_learned': 'Batching small tasks frees up deep focus blocks.',
      'random_thoughts': 'Seeded journal reflection for testing.',
      'tags': jsonEncode(['seeded']),
      'created_at': nowIso,
    });

    // 9. Gamification XP Logs & Profile bump
    int addedXp = 0;
    for (int d = 0; d < 10; d++) {
      final day = now.subtract(Duration(days: d));
      final xp = 20 + rng.nextInt(40);
      addedXp += xp;
      await db.insert('gamification_xp_logs', {
        'id': id(),
        'source_type': pick(['task', 'habit', 'focus']),
        'xp_amount': xp,
        'description': 'Seeded activity XP',
        'created_at': day.toIso8601String(),
      });
    }

    final profiles = await db.query('gamification_profile', limit: 1);
    if (profiles.isNotEmpty) {
      final curXp = (profiles.first['total_xp'] as int?) ?? 0;
      final nextXp = curXp + addedXp;
      final nextLevel = (nextXp ~/ 250) + 1;
      await db.update(
        'gamification_profile',
        {'total_xp': nextXp, 'level': nextLevel, 'updated_at': nowIso},
        where: 'id = ?',
        whereArgs: [profiles.first['id']],
      );
    }
  }
}
