import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'initial_seed.dart';
import 'schema.dart';

class AppDatabase {
  static AppDatabase? _instance;
  static Database? _db;

  AppDatabase._();

  static AppDatabase get instance => _instance ??= AppDatabase._();

  static void initPlatform() {
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
  }

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<void> initForTest() async {
    initPlatform();
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = await openDatabase(
      inMemoryDatabasePath,
      version: 1,
      onCreate: (db, version) async {
        await _createTables(db);
        await InitialDatabaseSeed.seed(db);
      },
    );
  }

  Future<Database> _initDatabase({String dbName = 'life_os.db', bool inMemory = false}) async {
    initPlatform();

    if (inMemory) {
      return await openDatabase(
        inMemoryDatabasePath,
        version: 1,
        onCreate: (db, version) async {
          await _createTables(db);
          await InitialDatabaseSeed.seed(db);
        },
        onOpen: (db) async {
          await _ensureSchemaUpdates(db);
        },
      );
    }

    String path;
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      final docDir = await getApplicationDocumentsDirectory();
      path = p.join(docDir.path, 'LifeOS', dbName);
      final dir = Directory(p.dirname(path));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
    } else {
      final dbPath = await getDatabasesPath();
      path = p.join(dbPath, dbName);
    }

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await _createTables(db);
        await InitialDatabaseSeed.seed(db);
      },
      onOpen: (db) async {
        await _ensureSchemaUpdates(db);
      },
    );
  }

  Future<void> _ensureSchemaUpdates(Database db) async {
    // Add columns if they do not exist
    try {
      await db.execute('ALTER TABLE tasks ADD COLUMN is_all_day INTEGER DEFAULT 0');
    } catch (_) {}
    try {
      await db.execute('ALTER TABLE tasks ADD COLUMN end_date TEXT');
    } catch (_) {}
    try {
      await db.execute('ALTER TABLE tasks ADD COLUMN recurrence_end_date TEXT');
    } catch (_) {}
    try {
      await db.execute('ALTER TABLE tasks ADD COLUMN eisenhower_quadrant TEXT');
    } catch (_) {}
    try {
      await db.execute('ALTER TABLE hub_items ADD COLUMN image_url TEXT');
    } catch (_) {}
    try {
      await db.execute('ALTER TABLE hub_items ADD COLUMN icon_name TEXT');
    } catch (_) {}
    try {
      await db.execute('ALTER TABLE habits ADD COLUMN start_date TEXT');
    } catch (_) {}
    try {
      await db.execute('ALTER TABLE habits ADD COLUMN end_date TEXT');
    } catch (_) {}
    try {
      await db.execute("ALTER TABLE habits ADD COLUMN time_of_day TEXT DEFAULT 'all'");
    } catch (_) {}
    try {
      await db.execute("ALTER TABLE habits ADD COLUMN priority TEXT DEFAULT 'medium'");
    } catch (_) {}
    try {
      await db.execute("ALTER TABLE habits ADD COLUMN days_of_week TEXT DEFAULT '[1,2,3,4,5,6,7]'");
    } catch (_) {}
    try {
      await db.execute("ALTER TABLE habit_logs ADD COLUMN status TEXT DEFAULT 'pending'");
    } catch (_) {}
    try {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS task_templates (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          description TEXT,
          priority TEXT DEFAULT 'medium',
          estimate_minutes INTEGER DEFAULT 30,
          is_all_day INTEGER DEFAULT 0,
          category TEXT DEFAULT 'General',
          subtasks_json TEXT,
          created_at TEXT NOT NULL
        )
      ''');
    } catch (_) {}
    try {
      // Align start_date for habits where start_date is null, empty, or precedes the earliest recorded log.
      // For habits with logs, align start_date to earliest log date if artificially set earlier
      await db.execute('''
        UPDATE habits 
        SET start_date = (SELECT MIN(date_str) FROM habit_logs WHERE habit_id = habits.id)
        WHERE id IN (SELECT habit_id FROM habit_logs)
          AND (start_date IS NULL OR start_date = '' OR start_date < (SELECT MIN(date_str) FROM habit_logs WHERE habit_id = habits.id));
      ''');
      // For habits with no logs at all, ensure start_date is today instead of distant seed past
      await db.execute('''
        UPDATE habits 
        SET start_date = date('now', 'localtime')
        WHERE id NOT IN (SELECT DISTINCT habit_id FROM habit_logs)
          AND (start_date IS NULL OR start_date = '' OR start_date < date('now', 'localtime'));
      ''');
    } catch (_) {}

    try {
      await db.execute("ALTER TABLE journal_entries ADD COLUMN tags TEXT DEFAULT '[]'");
    } catch (_) {}
    try {
      await db.execute('ALTER TABLE journal_entries ADD COLUMN updated_at TEXT');
    } catch (_) {}

    // Ensure all tables and indices exist in case of schema expansion
    await _createTables(db);
    await _seedDefaultTemplatesIfEmpty(db);
    await _seedDefaultGamificationIfEmpty(db);
    await _seedDefaultKnowledgeHubIfEmpty(db);
  }

  Future<void> _seedDefaultKnowledgeHubIfEmpty(Database db) async {
    try {
      final catCount = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM hub_topic_categories'),
      ) ?? 0;
      if (catCount == 0) {
        final now = DateTime.now().toIso8601String();
        final defaults = [
          {'id': 'topic-coding-ai', 'name': 'Coding & AI', 'color': 0xFF6366F1, 'position': 0, 'created_at': now},
          {'id': 'topic-3d-design', 'name': '3D & Design', 'color': 0xFFEC4899, 'position': 1, 'created_at': now},
          {'id': 'topic-content', 'name': 'Content & Storytelling', 'color': 0xFFF59E0B, 'position': 2, 'created_at': now},
          {'id': 'topic-tools', 'name': 'Tools & Utilities', 'color': 0xFF10B981, 'position': 3, 'created_at': now},
          {'id': 'topic-someday', 'name': 'Someday Reading', 'color': 0xFF0EA5E9, 'position': 4, 'created_at': now},
        ];
        for (final c in defaults) {
          await db.insert('hub_topic_categories', c, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
    } catch (_) {}
  }

  Future<void> _seedDefaultGamificationIfEmpty(Database db) async {
    try {
      final profileCount = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM gamification_profile'),
      ) ?? 0;
      if (profileCount == 0) {
        await db.insert('gamification_profile', {
          'id': 'default-profile',
          'total_xp': 120,
          'level': 2,
          'streak_freezes': 2,
          'updated_at': DateTime.now().toIso8601String(),
        });
      }

      final badgeCount = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM gamification_badges'),
      ) ?? 0;
      if (badgeCount == 0) {
        final badges = [
          {'id': 'b-first-step', 'code': 'first_task', 'title': 'First Step', 'description': 'Completed your first LifeOS task', 'icon': 'flag', 'unlocked_at': DateTime.now().toIso8601String()},
          {'id': 'b-streak-3', 'code': 'streak_3', 'title': 'Momentum', 'description': 'Maintained a 3-day habit streak', 'icon': 'bolt', 'unlocked_at': DateTime.now().toIso8601String()},
          {'id': 'b-polymath', 'code': 'polymath_init', 'title': 'Polymath Initiate', 'description': 'Began tracking multiple interest domains', 'icon': 'school', 'unlocked_at': null},
          {'id': 'b-deep-focus', 'code': 'deep_focus', 'title': 'Deep Workmaster', 'description': 'Logged over 2 hours of deep focus', 'icon': 'timer', 'unlocked_at': null},
          {'id': 'b-zen', 'code': 'mindful_journal', 'title': 'Mindful Scribe', 'description': 'Logged 7 daily evening reflections', 'icon': 'menu_book', 'unlocked_at': null},
        ];
        for (final b in badges) {
          await db.insert('gamification_badges', b);
        }
      }
    } catch (_) {}
  }

  Future<void> _seedDefaultTemplatesIfEmpty(Database db) async {
    try {
      final count = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM task_templates'),
      ) ?? 0;
      if (count == 0) {
        final now = DateTime.now().toIso8601String();
        final defaultTemplates = [
          {
            'id': 'template-deep-work',
            'title': 'Deep Work Session',
            'description': 'Uninterrupted 90-minute block for high-leverage focus.',
            'priority': 'high',
            'estimate_minutes': 90,
            'is_all_day': 0,
            'category': 'Focus',
            'subtasks_json': '["Close Slack and email tabs","Define 1 specific outcome","90-min focused timer","Quick log of progress"]',
            'created_at': now,
          },
          {
            'id': 'template-daily-planning',
            'title': 'Daily Morning Planning',
            'description': 'Review calendar, choose 3 MITs, clear inbox.',
            'priority': 'medium',
            'estimate_minutes': 15,
            'is_all_day': 0,
            'category': 'Planning',
            'subtasks_json': '["Review scheduled meetings","Select Top 3 Priorities","Scan task backlog"]',
            'created_at': now,
          },
          {
            'id': 'template-weekly-review',
            'title': 'Weekly Life & Project Review',
            'description': 'Reflect on accomplishments, clear inboxes, plan next week.',
            'priority': 'high',
            'estimate_minutes': 45,
            'is_all_day': 0,
            'category': 'Review',
            'subtasks_json': '["Review last week wins & metrics","Update project roadmaps","Plan priorities for next week","Clean workspace & digital files"]',
            'created_at': now,
          },
          {
            'id': 'template-code-review',
            'title': 'Code Architecture & QA Review',
            'description': 'Inspect pull request, verify unit tests, check edge cases.',
            'priority': 'medium',
            'estimate_minutes': 30,
            'is_all_day': 0,
            'category': 'Engineering',
            'subtasks_json': '["Read PR description and changes","Run unit & integration tests","Check performance & edge cases","Submit constructive feedback"]',
            'created_at': now,
          },
        ];
        for (final t in defaultTemplates) {
          await db.insert('task_templates', t);
        }
      }
    } catch (_) {}
  }

  Future<void> _createTables(Database db) async {
    for (final sql in DatabaseSchema.createTables) {
      await db.execute(sql);
    }
    for (final sql in DatabaseSchema.createIndices) {
      await db.execute(sql);
    }
  }

  // Backup & JSON Export
  Future<String> exportToJson() async {
    final db = await database;
    final Map<String, dynamic> data = {};

    final tables = [
      'tasks',
      'subtasks',
      'habits',
      'habit_logs',
      'focus_sessions',
      'roadmaps',
      'roadmap_stages',
      'topics',
      'lessons',
      'topic_resources',
      'goals',
      'milestones',
      'projects',
      'schedule_blocks',
      'journal_entries',
      'hub_seasons',
      'hub_topic_categories',
      'hub_items',
    ];

    for (final table in tables) {
      data[table] = await db.query(table);
    }

    data['exported_at'] = DateTime.now().toIso8601String();
    data['version'] = '1.0.0';
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  // Restore from JSON
  Future<void> restoreFromJson(String jsonString) async {
    final db = await database;
    final Map<String, dynamic> data = jsonDecode(jsonString) as Map<String, dynamic>;

    await db.transaction((txn) async {
      final tables = [
        'tasks',
        'subtasks',
        'habits',
        'habit_logs',
        'focus_sessions',
        'roadmaps',
        'roadmap_stages',
        'topics',
        'lessons',
        'topic_resources',
        'goals',
        'milestones',
        'projects',
        'schedule_blocks',
        'journal_entries',
        'hub_seasons',
        'hub_topic_categories',
        'hub_items',
      ];

      for (final table in tables.reversed) {
        await txn.delete(table);
      }

      for (final table in tables) {
        if (data.containsKey(table) && data[table] is List) {
          final rows = (data[table] as List).cast<Map<String, dynamic>>();
          for (final row in rows) {
            await txn.insert(table, row);
          }
        }
      }
    });
  }

  // Reset to sample data
  Future<void> resetToSampleData() => resetToSeedData();

  Future<void> resetToSeedData() async {
    final db = await database;
    await db.transaction((txn) async {
      final tables = [
        'subtasks',
        'tasks',
        'habit_logs',
        'habits',
        'focus_sessions',
        'topic_resources',
        'lessons',
        'topics',
        'roadmap_stages',
        'roadmaps',
        'milestones',
        'projects',
        'goals',
        'schedule_blocks',
        'journal_entries',
        'hub_seasons',
        'hub_topic_categories',
        'hub_items',
      ];
      for (final table in tables) {
        await txn.delete(table);
      }
      await InitialDatabaseSeed.seed(txn as Database);
    });
  }
}
