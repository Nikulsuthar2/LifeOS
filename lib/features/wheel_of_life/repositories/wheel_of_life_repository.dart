import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/app_database.dart';
import '../models/wheel_of_life.dart';

class WheelOfLifeRepository {
  final AppDatabase _dbProvider;
  static const _uuid = Uuid();

  WheelOfLifeRepository({AppDatabase? dbProvider})
      : _dbProvider = dbProvider ?? AppDatabase.instance;

  Future<Database> get _db => _dbProvider.database;

  Future<List<WheelSnapshot>> getSnapshots() async {
    final db = await _db;
    final rows = await db.query(
      'wheel_of_life_snapshots',
      orderBy: 'date_str DESC, created_at DESC',
    );
    return rows.map(WheelSnapshot.fromMap).toList();
  }

  Future<WheelSnapshot?> getLatestSnapshot() async {
    final db = await _db;
    final rows = await db.query(
      'wheel_of_life_snapshots',
      orderBy: 'date_str DESC, created_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return WheelSnapshot.fromMap(rows.first);
  }

  Future<void> saveSnapshot(WheelSnapshot snapshot) async {
    final db = await _db;
    final id = snapshot.id.isEmpty ? _uuid.v4() : snapshot.id;
    await db.insert(
      'wheel_of_life_snapshots',
      snapshot.copyWith(id: id).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteSnapshot(String id) async {
    final db = await _db;
    await db.delete(
      'wheel_of_life_snapshots',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
