import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_os/core/database/app_database.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory tempDir;

  setUpAll(() {
    AppDatabase.initPlatform();
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('lifeos_v2_test_');
  });

  tearDown(() async {
    await AppDatabase.instance.closeForTest();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('v1 fixture upgrades cleanly to v2 preserving row counts and field values', () async {
    final fixtureFile = File(p.join(Directory.current.path, 'test', 'fixtures', 'life_os_v1_fixture.db'));
    expect(await fixtureFile.exists(), isTrue, reason: 'Committed v1 fixture must exist');

    final copyPath = p.join(tempDir.path, 'v1_copy.db');
    await fixtureFile.copy(copyPath);

    // 1. Inspect v1 fixture BEFORE upgrade
    final rawV1 = await databaseFactoryFfi.openDatabase(copyPath, options: OpenDatabaseOptions(readOnly: true));
    final v1Version = Sqflite.firstIntValue(await rawV1.rawQuery('PRAGMA user_version'));
    expect(v1Version, 1);

    final preCounts = <String, int>{};
    for (final t in [
      'tasks',
      'habits',
      'habit_logs',
      'goals',
      'projects',
      'roadmaps',
      'notes',
      'journal_entries',
      'hub_items',
      'polymath_skills',
      'bucket_list',
    ]) {
      preCounts[t] = Sqflite.firstIntValue(await rawV1.rawQuery('SELECT COUNT(*) FROM $t')) ?? 0;
    }

    final preTask = (await rawV1.query('tasks', where: 'id = ?', whereArgs: ['task-v1-1'])).single;
    final preGoal = (await rawV1.query('goals', where: 'id = ?', whereArgs: ['goal-v1-1'])).single;
    final preBucket = (await rawV1.query('bucket_list', where: 'id = ?', whereArgs: ['bucket-v1-1'])).single;
    await rawV1.close();

    // 2. Run production v1 -> v2 upgrade
    final db = await AppDatabase.instance.openForTestAtPath(copyPath);
    final v2Version = Sqflite.firstIntValue(await db.rawQuery('PRAGMA user_version'));
    expect(v2Version, AppDatabase.currentSchemaVersion);

    // 3. Verify row counts & field values preserved
    for (final entry in preCounts.entries) {
      if (entry.key == 'hub_items') {
        // hub_items gets 1 mirrored bucket_list item in v2
        final postCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM hub_items')) ?? 0;
        expect(postCount, entry.value + preCounts['bucket_list']!);
      } else {
        final postCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM ${entry.key}')) ?? 0;
        expect(postCount, entry.value, reason: 'Row count mismatch in ${entry.key}');
      }
    }

    final postTask = (await db.query('tasks', where: 'id = ?', whereArgs: ['task-v1-1'])).single;
    expect(postTask['title'], preTask['title']);
    expect(postTask['priority'], preTask['priority']);
    expect(postTask['goal_id'], preTask['goal_id']);
    expect(postTask['is_all_day'], 0);

    final postGoal = (await db.query('goals', where: 'id = ?', whereArgs: ['goal-v1-1'])).single;
    expect(postGoal['title'], preGoal['title']);
    expect(postGoal['skill_tags'], '[]');

    final postRoadmap = (await db.query('roadmaps', where: 'id = ?', whereArgs: ['rm-v1-1'])).single;
    expect(postRoadmap.containsKey('goal_id'), isTrue);
    expect(postRoadmap['skill_tags'], '[]');

    final postNote = (await db.query('notes', where: 'id = ?', whereArgs: ['note-v1-1'])).single;
    expect(postNote['entry_type'], 'note');

    // Verify bucket_list item was mirrored into hub_items vault
    final mirroredHub = (await db.query('hub_items', where: 'id = ?', whereArgs: ['bucket-bucket-v1-1'])).single;
    expect(mirroredHub['title'], preBucket['title']);
    expect(mirroredHub['zone'], 'vault');
    expect(mirroredHub['media_type'], 'video');
  });

  test('v1 database with existing ad-hoc columns upgrades without duplicate-column error', () async {
    final partialPath = p.join(tempDir.path, 'v1_partial_adhoc.db');

    final rawDb = await databaseFactoryFfi.openDatabase(
      partialPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE tasks (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              description TEXT,
              status TEXT NOT NULL DEFAULT 'todo',
              priority TEXT NOT NULL DEFAULT 'medium',
              due_date TEXT,
              scheduled_time TEXT,
              estimate_minutes INTEGER DEFAULT 30,
              actual_minutes INTEGER DEFAULT 0,
              project_id TEXT,
              goal_id TEXT,
              roadmap_topic_id TEXT,
              is_top_priority INTEGER DEFAULT 0,
              is_all_day INTEGER DEFAULT 0,
              recurrence TEXT DEFAULT 'none',
              end_date TEXT,
              completed_at TEXT,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            );
          ''');
          await db.execute('''
            CREATE TABLE habits (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              description TEXT,
              category TEXT DEFAULT 'Health',
              tracking_type TEXT DEFAULT 'boolean',
              target_value REAL DEFAULT 1.0,
              unit TEXT DEFAULT 'times',
              frequency TEXT DEFAULT 'daily',
              start_date TEXT,
              time_of_day TEXT DEFAULT 'all',
              icon TEXT DEFAULT 'bolt',
              color INTEGER DEFAULT 4284704497,
              is_archived INTEGER DEFAULT 0,
              created_at TEXT NOT NULL
            );
          ''');
          await db.execute('''
            CREATE TABLE habit_logs (
              id TEXT PRIMARY KEY,
              habit_id TEXT NOT NULL,
              date_str TEXT NOT NULL,
              value REAL DEFAULT 0.0,
              is_completed INTEGER DEFAULT 0,
              status TEXT DEFAULT 'pending',
              notes TEXT
            );
          ''');
          await db.execute('''
            CREATE TABLE hub_items (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              url TEXT,
              image_url TEXT,
              media_type TEXT NOT NULL,
              zone TEXT NOT NULL DEFAULT 'inbox',
              energy_mode TEXT,
              topic_category TEXT,
              tags TEXT DEFAULT '[]',
              takeaway_note TEXT DEFAULT '',
              progress TEXT DEFAULT '',
              priority_order INTEGER DEFAULT 0,
              season_id TEXT,
              is_completed INTEGER DEFAULT 0,
              completed_at TEXT,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            );
          ''');
          await db.execute('''
            CREATE TABLE journal_entries (
              id TEXT PRIMARY KEY,
              date_str TEXT NOT NULL,
              mood TEXT DEFAULT 'good',
              tags TEXT DEFAULT '[]',
              created_at TEXT NOT NULL
            );
          ''');
          await db.execute('''
            CREATE TABLE task_templates (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              created_at TEXT NOT NULL
            );
          ''');
          await db.insert('tasks', {
            'id': 'partial-task-1',
            'title': 'Existing ad-hoc column task',
            'is_all_day': 1,
            'created_at': '2026-12-01T00:00:00.000Z',
            'updated_at': '2026-12-01T00:00:00.000Z',
          });
        },
      ),
    );
    await rawDb.close();

    // Must upgrade to v2 without throwing duplicate column name SQL errors
    final db = await AppDatabase.instance.openForTestAtPath(partialPath);
    expect(Sqflite.firstIntValue(await db.rawQuery('PRAGMA user_version')), AppDatabase.currentSchemaVersion);

    final task = (await db.query('tasks', where: 'id = ?', whereArgs: ['partial-task-1'])).single;
    expect(task['title'], 'Existing ad-hoc column task');
    expect(task['is_all_day'], 1);
    expect(task.containsKey('eisenhower_quadrant'), isTrue);
  });

  test('JSON export, wipe, and import round-trip matches every table row-for-row', () async {
    await AppDatabase.instance.initForTest();
    final db = await AppDatabase.instance.database;

    // Seed additional rows in tables not populated by InitialDatabaseSeed
    const now = '2026-12-21T10:00:00.000Z';
    await db.insert('notes', {
      'id': 'rt-note-1',
      'title': 'Round-trip Note',
      'content': 'Testing full JSON coverage',
      'entry_type': 'note',
      'created_at': now,
      'updated_at': now,
    });
    await db.insert('health_water_logs', {
      'id': 'rt-water-1',
      'date_str': '2026-12-21',
      'glasses_drank': 5,
      'target_glasses': 8,
      'updated_at': now,
    });
    await db.insert('polymath_skills', {
      'id': 'rt-skill-1',
      'title': 'Distributed Systems',
      'domain': 'Tech',
      'level': 2,
      'xp': 120,
      'created_at': now,
    });
    await db.insert('bucket_list', {
      'id': 'rt-bucket-1',
      'title': 'Read Dune',
      'category': 'Book',
      'status': 'wishlist',
      'created_at': now,
    });

    // Capture snapshot of every table in AppDatabase.allTables
    final originalData = <String, List<Map<String, Object?>>>{};
    for (final table in AppDatabase.allTables) {
      originalData[table] = await db.query(table);
    }

    // Export JSON and verify all 34 tables are present
    final jsonStr = await AppDatabase.instance.exportToJson();
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    for (final table in AppDatabase.allTables) {
      expect(decoded.containsKey(table), isTrue, reason: 'JSON missing table $table');
    }

    // Wipe all tables
    for (final table in AppDatabase.allTables.reversed) {
      await db.delete(table);
      final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM $table')) ?? 0;
      expect(count, 0, reason: 'Table $table was not wiped');
    }

    // Restore from JSON
    await AppDatabase.instance.restoreFromJson(jsonStr);

    // Compare every table's rows against original snapshot
    for (final table in AppDatabase.allTables) {
      final restoredRows = await db.query(table);
      expect(
        restoredRows.length,
        originalData[table]!.length,
        reason: 'Row count mismatch after restore in $table',
      );
      expect(
        restoredRows,
        equals(originalData[table]),
        reason: 'Row contents mismatch after restore in $table',
      );
    }
  });
}
