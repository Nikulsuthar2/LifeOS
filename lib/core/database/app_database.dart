import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'initial_seed.dart';
import 'random_test_seeder.dart';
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

  static const int currentSchemaVersion = 3;

  /// All schema tables in parent-before-child order for safe FK-ordered restore.
  static const List<String> allTables = [
    'tasks',
    'task_templates',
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
    'project_features',
    'schedule_blocks',
    'journal_entries',
    'notes',
    'health_vitals',
    'health_water_logs',
    'health_sleep_logs',
    'health_workouts',
    'health_products',
    'health_product_logs',
    'health_meals',
    'routines_24h',
    'polymath_skills',
    'bucket_list',
    'gamification_profile',
    'gamification_badges',
    'gamification_xp_logs',
    'hub_seasons',
    'hub_topic_categories',
    'hub_items',
    'wheel_of_life_snapshots',
  ];

  Future<void> initForTest() async {
    initPlatform();
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = await openDatabase(
      inMemoryDatabasePath,
      version: currentSchemaVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Opens an existing SQLite file at [path] using the production schema version
  /// and upgrade path. Primarily used by migration tests against v1 fixtures.
  Future<Database> openForTestAtPath(String path) async {
    initPlatform();
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = await openDatabase(
      path,
      version: currentSchemaVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _db!;
  }

  /// Closes the active test database handle (needed on Windows before deleting temp files).
  Future<void> closeForTest() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }

  Future<Database> _initDatabase({String dbName = 'life_os.db', bool inMemory = false}) async {
    initPlatform();

    if (inMemory) {
      return await openDatabase(
        inMemoryDatabasePath,
        version: currentSchemaVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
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
      version: currentSchemaVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await _createTables(db);
    await InitialDatabaseSeed.seed(db);
    await _seedDefaultTemplatesIfEmpty(db);
    await _seedDefaultGamificationIfEmpty(db);
    await _seedDefaultKnowledgeHubIfEmpty(db);
  }

  Future<void> _addColumnIfMissing(
    Database db,
    String table,
    String column,
    String definition,
  ) async {
    final cols = await db.rawQuery('PRAGMA table_info($table)');
    final exists = cols.any((c) => c['name'] == column);
    if (!exists) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // 1. Ensure all v1 & v2 tables exist (e.g. task_templates, health_*, routines_24h, etc.)
      for (final sql in DatabaseSchema.createTables) {
        await db.execute(sql);
      }

      // 2. Safely add any legacy v1 ad-hoc columns that might be missing on older DBs
      await _addColumnIfMissing(db, 'tasks', 'is_all_day', 'INTEGER DEFAULT 0');
      await _addColumnIfMissing(db, 'tasks', 'end_date', 'TEXT');
      await _addColumnIfMissing(db, 'tasks', 'recurrence_end_date', 'TEXT');
      await _addColumnIfMissing(db, 'tasks', 'eisenhower_quadrant', 'TEXT');
      await _addColumnIfMissing(db, 'hub_items', 'image_url', 'TEXT');
      await _addColumnIfMissing(db, 'hub_items', 'icon_name', 'TEXT');
      await _addColumnIfMissing(db, 'habits', 'start_date', 'TEXT');
      await _addColumnIfMissing(db, 'habits', 'end_date', 'TEXT');
      await _addColumnIfMissing(db, 'habits', 'time_of_day', "TEXT DEFAULT 'all'");
      await _addColumnIfMissing(db, 'habits', 'priority', "TEXT DEFAULT 'medium'");
      await _addColumnIfMissing(db, 'habits', 'days_of_week', "TEXT DEFAULT '[1,2,3,4,5,6,7]'");
      await _addColumnIfMissing(db, 'habit_logs', 'status', "TEXT DEFAULT 'pending'");
      await _addColumnIfMissing(db, 'journal_entries', 'tags', "TEXT DEFAULT '[]'");
      await _addColumnIfMissing(db, 'journal_entries', 'updated_at', 'TEXT');

      // 3. One-time backfill of habits.start_date
      await db.execute('''
        UPDATE habits
        SET start_date = (SELECT MIN(date_str) FROM habit_logs WHERE habit_id = habits.id)
        WHERE id IN (SELECT habit_id FROM habit_logs)
          AND (start_date IS NULL OR start_date = '' OR start_date < (SELECT MIN(date_str) FROM habit_logs WHERE habit_id = habits.id));
      ''');
      await db.execute('''
        UPDATE habits
        SET start_date = date('now', 'localtime')
        WHERE id NOT IN (SELECT DISTINCT habit_id FROM habit_logs)
          AND (start_date IS NULL OR start_date = '' OR start_date < date('now', 'localtime'));
      ''');

      // 4. Add new v2 linking columns
      await _addColumnIfMissing(db, 'roadmaps', 'goal_id', 'TEXT');
      await _addColumnIfMissing(db, 'roadmaps', 'skill_tags', "TEXT DEFAULT '[]'");
      await _addColumnIfMissing(db, 'goals', 'skill_tags', "TEXT DEFAULT '[]'");
      await _addColumnIfMissing(db, 'notes', 'entry_type', "TEXT DEFAULT 'note'");
      await _addColumnIfMissing(db, 'hub_items', 'goal_id', 'TEXT');
      await _addColumnIfMissing(db, 'hub_items', 'project_id', 'TEXT');

      // 5. Mirror legacy bucket_list items into hub_items (zone = 'vault') without deleting bucket_list
      final bucketRows = await db.query('bucket_list');
      final now = DateTime.now().toIso8601String();
      for (final row in bucketRows) {
        final bucketId = row['id'] as String;
        final mirroredId = 'bucket-$bucketId';
        final category = (row['category'] as String? ?? 'Other').toLowerCase();
        final mediaType = category == 'book'
            ? 'book'
            : (category == 'movie' || category == 'anime' || category == 'series')
                ? 'video'
                : 'article';
        final isDone = (row['status'] as String?) == 'completed' ? 1 : 0;
        await db.insert(
          'hub_items',
          {
            'id': mirroredId,
            'title': row['title'] ?? 'Untitled',
            'image_url': row['cover_url'],
            'media_type': mediaType,
            'zone': 'vault',
            'topic_category': row['category'],
            'tags': '["bucket_list"]',
            'takeaway_note': row['notes'] ?? '',
            'is_completed': isDone,
            'completed_at': row['completed_at'],
            'created_at': row['created_at'] ?? now,
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      // 6. Create all indices after columns exist
      for (final sql in DatabaseSchema.createIndices) {
        await db.execute(sql);
      }

      // 7. Seed default metadata if empty
      await _seedDefaultTemplatesIfEmpty(db);
      await _seedDefaultGamificationIfEmpty(db);
      await _seedDefaultKnowledgeHubIfEmpty(db);
    }

    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS wheel_of_life_snapshots (
          id TEXT PRIMARY KEY,
          date_str TEXT NOT NULL,
          mission INTEGER NOT NULL DEFAULT 5,
          money INTEGER NOT NULL DEFAULT 5,
          growth INTEGER NOT NULL DEFAULT 5,
          body INTEGER NOT NULL DEFAULT 5,
          mind INTEGER NOT NULL DEFAULT 5,
          heart INTEGER NOT NULL DEFAULT 5,
          friends INTEGER NOT NULL DEFAULT 5,
          family INTEGER NOT NULL DEFAULT 5,
          romantic INTEGER NOT NULL DEFAULT 5,
          note TEXT DEFAULT '',
          created_at TEXT NOT NULL
        );
      ''');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_wheel_snapshots_date ON wheel_of_life_snapshots(date_str);',
      );
    }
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

  // Backup & JSON Export (all 34 schema tables)
  Future<String> exportToJson() async {
    final db = await database;
    final Map<String, dynamic> data = {};

    for (final table in allTables) {
      data[table] = await db.query(table);
    }

    data['exported_at'] = DateTime.now().toIso8601String();
    data['schema_version'] = currentSchemaVersion;
    data['version'] = '2.0.0';
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  // Restore from JSON
  Future<void> restoreFromJson(String jsonString) async {
    final db = await database;
    final Map<String, dynamic> data = jsonDecode(jsonString) as Map<String, dynamic>;

    await db.transaction((txn) async {
      for (final table in allTables.reversed) {
        await txn.delete(table);
      }

      for (final table in allTables) {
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

  /// Wipes all user data across all 34 tables for a completely clean fresh start.
  Future<void> wipeAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      for (final table in allTables.reversed) {
        await txn.delete(table);
      }
      await txn.insert('gamification_profile', {
        'id': 'default-profile',
        'total_xp': 0,
        'level': 1,
        'streak_freezes': 2,
        'updated_at': DateTime.now().toIso8601String(),
      });
    });
  }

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
    'wheel_of_life_snapshots',
      ];
      for (final table in tables) {
        await txn.delete(table);
      }
      await InitialDatabaseSeed.seed(txn as Database);
    });
  }

  /// Inserts realistic randomized test records across all LifeOS modules.
  Future<void> seedRandomTestData({int? randomSeed}) async {
    final db = await database;
    await db.transaction((txn) async {
      await RandomTestSeeder.seed(txn, randomSeed: randomSeed);
    });
  }
}
