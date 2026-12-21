import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Generates a real LifeOS v1 SQLite database fixture at
/// `test/fixtures/life_os_v1_fixture.db` for migration testing.
///
/// Run from repository root:
///   dart run test/fixtures/generate_v1_fixture.dart
Future<void> main() async {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  final fixturePath = p.join(
    Directory.current.path,
    'test',
    'fixtures',
    'life_os_v1_fixture.db',
  );

  final file = File(fixturePath);
  if (await file.exists()) {
    await file.delete();
  }
  await file.parent.create(recursive: true);

  final db = await factory.openDatabase(
    fixturePath,
    options: OpenDatabaseOptions(
      version: 1,
      onCreate: (db, version) async {
        // Minimal v1 schema before some ad-hoc columns were added,
        // plus core tables populated with realistic user data.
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
            recurrence TEXT DEFAULT 'none',
            completed_at TEXT,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          );
        ''');

        await db.execute('''
          CREATE TABLE subtasks (
            id TEXT PRIMARY KEY,
            task_id TEXT NOT NULL,
            title TEXT NOT NULL,
            is_completed INTEGER DEFAULT 0,
            position INTEGER DEFAULT 0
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
            notes TEXT
          );
        ''');

        await db.execute('''
          CREATE TABLE goals (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            description TEXT,
            category TEXT DEFAULT 'Career',
            target_date TEXT,
            status TEXT DEFAULT 'active',
            created_at TEXT NOT NULL
          );
        ''');

        await db.execute('''
          CREATE TABLE milestones (
            id TEXT PRIMARY KEY,
            goal_id TEXT NOT NULL,
            title TEXT NOT NULL,
            is_completed INTEGER DEFAULT 0,
            due_date TEXT
          );
        ''');

        await db.execute('''
          CREATE TABLE projects (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            description TEXT,
            category_id TEXT,
            goal_id TEXT,
            status TEXT DEFAULT 'active',
            target_date TEXT,
            color INTEGER DEFAULT 4284704497,
            created_at TEXT NOT NULL
          );
        ''');

        await db.execute('''
          CREATE TABLE roadmaps (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            description TEXT,
            category TEXT DEFAULT 'Tech',
            color INTEGER DEFAULT 4284704497,
            icon TEXT DEFAULT 'school',
            status TEXT DEFAULT 'active',
            created_at TEXT NOT NULL
          );
        ''');

        await db.execute('''
          CREATE TABLE notes (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            content TEXT NOT NULL DEFAULT '',
            folder TEXT DEFAULT 'General',
            tags TEXT DEFAULT '[]',
            is_pinned INTEGER DEFAULT 0,
            color INTEGER DEFAULT 0,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          );
        ''');

        await db.execute('''
          CREATE TABLE journal_entries (
            id TEXT PRIMARY KEY,
            date_str TEXT NOT NULL,
            mood TEXT DEFAULT 'good',
            went_well TEXT,
            could_improve TEXT,
            lessons_learned TEXT,
            random_thoughts TEXT,
            created_at TEXT NOT NULL
          );
        ''');

        await db.execute('''
          CREATE TABLE hub_items (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            url TEXT,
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
          CREATE TABLE polymath_skills (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            domain TEXT NOT NULL,
            level INTEGER DEFAULT 1,
            status TEXT DEFAULT 'active',
            xp INTEGER DEFAULT 0,
            notes TEXT,
            created_at TEXT NOT NULL
          );
        ''');

        await db.execute('''
          CREATE TABLE bucket_list (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            category TEXT NOT NULL,
            status TEXT DEFAULT 'wishlist',
            rating REAL DEFAULT 0.0,
            target_date TEXT,
            completed_at TEXT,
            notes TEXT,
            cover_url TEXT,
            created_at TEXT NOT NULL
          );
        ''');

        const now = '2026-12-01T09:00:00.000Z';

        await db.insert('goals', {
          'id': 'goal-v1-1',
          'title': 'Become AI Systems Engineer',
          'description': 'Master ML & Flutter architecture',
          'category': 'Career',
          'status': 'active',
          'created_at': now,
        });

        await db.insert('projects', {
          'id': 'proj-v1-1',
          'title': 'LifeOS Unified App',
          'description': 'Unify all personal modules',
          'goal_id': 'goal-v1-1',
          'status': 'active',
          'created_at': now,
        });

        await db.insert('roadmaps', {
          'id': 'rm-v1-1',
          'title': 'AI & ML Foundations',
          'description': 'Core math and neural nets',
          'category': 'AI/ML',
          'status': 'active',
          'created_at': now,
        });

        await db.insert('tasks', {
          'id': 'task-v1-1',
          'title': 'Review SQLite migrations',
          'description': 'Verify v1 to v2 upgrade safety',
          'status': 'todo',
          'priority': 'high',
          'due_date': '2026-12-21',
          'scheduled_time': '10:00',
          'project_id': 'proj-v1-1',
          'goal_id': 'goal-v1-1',
          'is_top_priority': 1,
          'created_at': now,
          'updated_at': now,
        });

        await db.insert('tasks', {
          'id': 'task-v1-2',
          'title': 'Write unit tests',
          'status': 'done',
          'priority': 'medium',
          'completed_at': now,
          'created_at': now,
          'updated_at': now,
        });

        await db.insert('habits', {
          'id': 'habit-v1-1',
          'title': 'Morning Hydration',
          'category': 'Health',
          'created_at': '2026-11-01T07:00:00.000Z',
        });

        await db.insert('habit_logs', {
          'id': 'hlog-v1-1',
          'habit_id': 'habit-v1-1',
          'date_str': '2026-12-10',
          'value': 1.0,
          'is_completed': 1,
        });

        await db.insert('notes', {
          'id': 'note-v1-1',
          'title': 'Architecture Thoughts',
          'content': 'Keep single source of truth.',
          'folder': 'Engineering',
          'is_pinned': 1,
          'created_at': now,
          'updated_at': now,
        });

        await db.insert('journal_entries', {
          'id': 'journal-v1-1',
          'date_str': '2026-12-20',
          'mood': 'great',
          'went_well': 'Planned LifeOS v2 architecture',
          'created_at': now,
        });

        await db.insert('hub_items', {
          'id': 'hub-v1-1',
          'title': 'Designing Data-Intensive Applications',
          'media_type': 'book',
          'zone': 'active',
          'tags': '["architecture","databases"]',
          'created_at': now,
          'updated_at': now,
        });

        await db.insert('polymath_skills', {
          'id': 'skill-v1-1',
          'title': 'Systems Architecture',
          'domain': 'Tech',
          'level': 3,
          'xp': 250,
          'created_at': now,
        });

        await db.insert('bucket_list', {
          'id': 'bucket-v1-1',
          'title': 'Watch Interstellar in IMAX',
          'category': 'Movie',
          'status': 'wishlist',
          'notes': 'Rewatch with great sound',
          'created_at': now,
        });
      },
    ),
  );

  await db.close();
  stdout.writeln('Generated v1 fixture at: $fixturePath');
}
