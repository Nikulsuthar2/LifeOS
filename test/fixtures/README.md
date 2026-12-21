# LifeOS v1 Database Fixture

`life_os_v1_fixture.db` is a real SQLite database file (schema `user_version = 1`) representing a legacy LifeOS v1 database with sample rows across tasks, habits, habit_logs, roadmaps, goals, projects, routines, notes, journal_entries, health logs, polymath_skills, bucket_list, gamification, and knowledge hub tables.

## How to Regenerate

From the repository root, run:

```bash
dart run test/fixtures/generate_v1_fixture.dart
```

This overwrites `test/fixtures/life_os_v1_fixture.db` using `sqflite_common_ffi`.
