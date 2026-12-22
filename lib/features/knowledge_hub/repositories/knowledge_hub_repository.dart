import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/database/app_database.dart';
import '../../../core/models/knowledge_hub.dart';

final knowledgeHubRepositoryProvider = Provider<KnowledgeHubRepository>((ref) {
  return KnowledgeHubRepository();
});

class ActiveSlotStatus {
  final int? cap;
  final List<HubItem> occupants;

  const ActiveSlotStatus({required this.cap, required this.occupants});

  bool get isFull => cap != null && occupants.length >= cap!;
}

class WaitingRoomCapWarnings {
  final int projectsCount;
  final int booksCount;
  final int mediaCount; // videos + reels + articles

  const WaitingRoomCapWarnings({
    required this.projectsCount,
    required this.booksCount,
    required this.mediaCount,
  });

  bool get projectsOver => projectsCount > 3;
  bool get booksOver => booksCount > 3;
  bool get mediaOver => mediaCount > 5;
  bool get hasAnyWarning => projectsOver || booksOver || mediaOver;
}

class KnowledgeHubRepository {
  Future<Database> get _db async => await AppDatabase.instance.database;

  // --- WIP Cap Rules ---
  static int? activeSlotCap(HubEnergyMode mode, HubMediaType type) {
    if (mode == HubEnergyMode.deepFocus) {
      switch (type) {
        case HubMediaType.project:
          return 2;
        case HubMediaType.book:
          return 1;
        case HubMediaType.video:
          return 1;
        case HubMediaType.reel:
        case HubMediaType.article:
        case HubMediaType.tool:
        case HubMediaType.bucket:
        case HubMediaType.watchlist:
          return null;
      }
    } else {
      // Light / Recharge: Max 1 Book, plus casual/weekend Videos or Articles
      if (type == HubMediaType.book) return 1;
      return null;
    }
  }

  // --- Seasons ---
  Future<HubSeason?> getActiveSeason() async {
    final db = await _db;
    final rows = await db.query(
      'hub_seasons',
      where: 'status = ?',
      whereArgs: ['active'],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return HubSeason.fromMap(rows.first);
  }

  Future<List<HubSeason>> getArchivedSeasons() async {
    final db = await _db;
    final rows = await db.query(
      'hub_seasons',
      where: 'status = ?',
      whereArgs: ['archived'],
      orderBy: 'end_date DESC',
    );
    return rows.map(HubSeason.fromMap).toList();
  }

  Future<void> upsertSeason(HubSeason season) async {
    final db = await _db;
    await db.transaction((txn) async {
      if (season.isActive) {
        await txn.update(
          'hub_seasons',
          {'status': 'archived'},
          where: 'status = ? AND id != ?',
          whereArgs: ['active', season.id],
        );
      }
      await txn.insert(
        'hub_seasons',
        season.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> finishSeason({
    required String seasonId,
    bool moveIncompleteToWaitingRoom = false,
  }) async {
    final db = await _db;
    final nowStr = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.update(
        'hub_seasons',
        {'status': 'archived'},
        where: 'id = ?',
        whereArgs: [seasonId],
      );
      // Move completed active items to archive
      await txn.update(
        'hub_items',
        {
          'zone': HubZone.archive.value,
          'energy_mode': null,
          'updated_at': nowStr,
        },
        where: 'zone = ? AND is_completed = 1',
        whereArgs: [HubZone.active.value],
      );
      if (moveIncompleteToWaitingRoom) {
        await txn.update(
          'hub_items',
          {
            'zone': HubZone.waitingRoom.value,
            'energy_mode': null,
            'season_id': null,
            'updated_at': nowStr,
          },
          where: 'zone = ? AND is_completed = 0',
          whereArgs: [HubZone.active.value],
        );
      }
    });
  }

  // --- Topic Categories ---
  Future<List<HubTopicCategory>> getTopicCategories() async {
    final db = await _db;
    final rows = await db.query(
      'hub_topic_categories',
      orderBy: 'position ASC, name ASC',
    );
    return rows.map(HubTopicCategory.fromMap).toList();
  }

  Future<void> insertTopicCategory(HubTopicCategory category) async {
    final db = await _db;
    await db.insert(
      'hub_topic_categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteTopicCategory(String id) async {
    final db = await _db;
    await db.delete('hub_topic_categories', where: 'id = ?', whereArgs: [id]);
  }

  // --- Hub Items ---
  Future<List<HubItem>> getAllItems() async {
    final db = await _db;
    final rows = await db.query(
      'hub_items',
      orderBy: 'priority_order ASC, updated_at DESC',
    );
    return rows.map(HubItem.fromMap).toList();
  }

  Future<List<HubItem>> getItemsByZone(HubZone zone) async {
    final db = await _db;
    final orderBy = zone == HubZone.waitingRoom
        ? 'priority_order ASC, created_at ASC'
        : 'updated_at DESC';
    final rows = await db.query(
      'hub_items',
      where: 'zone = ?',
      whereArgs: [zone.value],
      orderBy: orderBy,
    );
    return rows.map(HubItem.fromMap).toList();
  }

  Future<List<HubItem>> searchVault({
    String? query,
    HubMediaType? mediaType,
    String? topicCategory,
  }) async {
    final db = await _db;
    final conditions = <String>['zone = ?'];
    final args = <dynamic>[HubZone.vault.value];

    if (mediaType != null) {
      conditions.add('media_type = ?');
      args.add(mediaType.value);
    }

    if (topicCategory != null && topicCategory.isNotEmpty && topicCategory != 'All') {
      conditions.add('topic_category = ?');
      args.add(topicCategory);
    }

    if (query != null && query.trim().isNotEmpty) {
      final term = '%${query.trim()}%';
      conditions.add('(title LIKE ? OR takeaway_note LIKE ? OR tags LIKE ?)');
      args.addAll([term, term, term]);
    }

    final rows = await db.rawQuery(
      'SELECT * FROM hub_items WHERE ${conditions.join(' AND ')} ORDER BY updated_at DESC',
      args,
    );
    return rows.map(HubItem.fromMap).toList();
  }

  Future<void> upsertItem(HubItem item) async {
    final db = await _db;
    await db.insert(
      'hub_items',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteItem(String id) async {
    final db = await _db;
    await db.delete('hub_items', where: 'id = ?', whereArgs: [id]);
  }

  Future<ActiveSlotStatus> checkActiveSlot(
    HubEnergyMode targetMode,
    HubMediaType mediaType, {
    String? excludeItemId,
  }) async {
    final cap = activeSlotCap(targetMode, mediaType);
    final activeItems = await getItemsByZone(HubZone.active);
    final occupants = activeItems.where((i) {
      if (excludeItemId != null && i.id == excludeItemId) return false;
      return i.energyMode == targetMode && i.mediaType == mediaType;
    }).toList();
    return ActiveSlotStatus(cap: cap, occupants: occupants);
  }

  Future<void> moveItem({
    required HubItem item,
    required HubZone targetZone,
    HubEnergyMode? energyMode,
    String? topicCategory,
    String? seasonId,
    bool? markCompleted,
  }) async {
    final db = await _db;
    int priorityOrder = item.priorityOrder;
    if (targetZone == HubZone.waitingRoom && item.zone != HubZone.waitingRoom) {
      final waiting = await getItemsByZone(HubZone.waitingRoom);
      priorityOrder = waiting.isEmpty
          ? 1
          : waiting.map((e) => e.priorityOrder).reduce((a, b) => a > b ? a : b) + 1;
    }

    final completed = markCompleted ?? (targetZone == HubZone.archive ? true : item.isCompleted);
    final updated = item.copyWith(
      zone: targetZone,
      energyMode: targetZone == HubZone.active ? energyMode : null,
      clearEnergyMode: targetZone != HubZone.active,
      topicCategory: topicCategory ?? item.topicCategory,
      seasonId: targetZone == HubZone.active ? (seasonId ?? item.seasonId) : item.seasonId,
      priorityOrder: priorityOrder,
      isCompleted: completed,
      completedAt: completed ? (item.completedAt ?? DateTime.now()) : null,
      clearCompletedAt: !completed,
      updatedAt: DateTime.now(),
    );

    await db.update(
      'hub_items',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  /// Atomic One-In, One-Out enforcement swap
  Future<void> swapAndMoveToActive({
    required HubItem incoming,
    required HubItem outgoing,
    required HubEnergyMode targetMode,
    required HubZone outgoingDestination, // waitingRoom or archive
    String? seasonId,
  }) async {
    final db = await _db;
    final now = DateTime.now();

    await db.transaction((txn) async {
      int nextWaitingPriority = outgoing.priorityOrder;
      if (outgoingDestination == HubZone.waitingRoom) {
        final rows = await txn.query(
          'hub_items',
          columns: ['priority_order'],
          where: 'zone = ?',
          whereArgs: [HubZone.waitingRoom.value],
        );
        final maxOrder = rows.isEmpty
            ? 0
            : rows.map((r) => (r['priority_order'] as int?) ?? 0).reduce((a, b) => a > b ? a : b);
        nextWaitingPriority = maxOrder + 1;
      }

      final outgoingCompleted = outgoingDestination == HubZone.archive;
      final updatedOutgoing = outgoing.copyWith(
        zone: outgoingDestination,
        clearEnergyMode: true,
        priorityOrder: nextWaitingPriority,
        isCompleted: outgoingCompleted ? true : outgoing.isCompleted,
        completedAt: outgoingCompleted ? now : outgoing.completedAt,
        updatedAt: now,
      );

      final updatedIncoming = incoming.copyWith(
        zone: HubZone.active,
        energyMode: targetMode,
        seasonId: seasonId ?? incoming.seasonId,
        isCompleted: false,
        clearCompletedAt: true,
        updatedAt: now,
      );

      await txn.update(
        'hub_items',
        updatedOutgoing.toMap(),
        where: 'id = ?',
        whereArgs: [outgoing.id],
      );
      await txn.update(
        'hub_items',
        updatedIncoming.toMap(),
        where: 'id = ?',
        whereArgs: [incoming.id],
      );
    });
  }

  Future<void> reorderWaitingRoom(List<HubItem> orderedItems) async {
    final db = await _db;
    final nowStr = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      for (int i = 0; i < orderedItems.length; i++) {
        await txn.update(
          'hub_items',
          {'priority_order': i + 1, 'updated_at': nowStr},
          where: 'id = ?',
          whereArgs: [orderedItems[i].id],
        );
      }
    });
  }

  static WaitingRoomCapWarnings computeWaitingRoomWarnings(List<HubItem> waitingItems) {
    final projects = waitingItems.where((i) => i.mediaType == HubMediaType.project).length;
    final books = waitingItems.where((i) => i.mediaType == HubMediaType.book).length;
    final media = waitingItems
        .where((i) =>
            i.mediaType == HubMediaType.video ||
            i.mediaType == HubMediaType.reel ||
            i.mediaType == HubMediaType.article)
        .length;
    return WaitingRoomCapWarnings(
      projectsCount: projects,
      booksCount: books,
      mediaCount: media,
    );
  }
}
