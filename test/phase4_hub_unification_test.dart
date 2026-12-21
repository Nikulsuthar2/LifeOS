import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_os/core/database/app_database.dart';
import 'package:life_os/core/models/knowledge_hub.dart';
import 'package:life_os/features/knowledge_hub/repositories/knowledge_hub_repository.dart';
import 'package:life_os/features/knowledge_hub/screens/knowledge_hub_screen.dart';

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

  test('Moving HubItem between zones preserves all tags and metadata', () async {
    final repo = KnowledgeHubRepository();
    final item = HubItem(
      id: 'zone-tag-test-1',
      title: 'Systems Engineering Book',
      mediaType: HubMediaType.book,
      zone: HubZone.inbox,
      topicCategory: 'Coding & AI',
      tags: ['systems', 'distributed', 'must-read'],
      takeawayNote: 'Key chapters on consensus',
    );
    await repo.upsertItem(item);

    // Move Inbox -> Active -> Waiting -> Vault
    for (final targetZone in [HubZone.active, HubZone.waitingRoom, HubZone.vault]) {
      final current = (await repo.getItemsByZone(
        targetZone == HubZone.active
            ? HubZone.inbox
            : targetZone == HubZone.waitingRoom
                ? HubZone.active
                : HubZone.waitingRoom,
      ))
          .firstWhere((e) => e.id == item.id);

      await repo.upsertItem(current.copyWith(zone: targetZone));

      final moved = (await repo.getItemsByZone(targetZone)).firstWhere((e) => e.id == item.id);
      expect(moved.tags, equals(['systems', 'distributed', 'must-read']));
      expect(moved.topicCategory, 'Coding & AI');
      expect(moved.takeawayNote, 'Key chapters on consensus');
    }
  });

  testWidgets(
    'Hub hides Season banner when none active, toggles Archive filter, and shows unified Notes & Journal',
    timeout: const Timeout(Duration(seconds: 20)),
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final nowIso = DateTime.now().toIso8601String();

      await tester.runAsync(() async {
        final db = await AppDatabase.instance.database;
        await db.delete('hub_seasons');
        await db.delete('notes');
        await db.delete('journal_entries');

        await db.insert('notes', {
          'id': 'hub-note-1',
          'title': 'Hub Unified Note',
          'content': 'Stored cleanly inside Hub',
          'folder': 'General',
          'entry_type': 'note',
          'created_at': nowIso,
          'updated_at': nowIso,
        });
        await db.insert('journal_entries', {
          'id': 'hub-journal-1',
          'date_str': '2026-12-21',
          'mood': 'focused',
          'went_well': 'Unified Hub tabs and filters',
          'created_at': nowIso,
        });
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: KnowledgeHubScreen()),
        ),
      );
      await _pumpUntilFound(tester, find.text('Notes & Journal'));

      // Season banner is hidden by default when no active season exists
      expect(find.text('No Active Season'), findsNothing);

      // Toggle Season prompt via header button
      await _pumpUntilFound(tester, find.byKey(const Key('hub_season_toggle_btn')));
      await tester.tap(find.byKey(const Key('hub_season_toggle_btn')));
      await _pumpUntilFound(tester, find.text('No Active Season'));
      expect(find.text('No Active Season'), findsOneWidget);

      // Toggle Archive filter in header (Archive is a filter, not a zone tab)
      await tester.tap(find.byKey(const Key('hub_archive_filter_btn')));
      await _pumpUntilFound(tester, find.text('Archive Filter Active'));
      expect(find.text('Archive Filter Active'), findsOneWidget);

      // Exit Archive filter back to Zones
      await tester.tap(find.text('Back to Zones'));
      await _pumpUntilFound(tester, find.text('Notes & Journal'));

      // Open Notes & Journal tab and verify both Note and Journal Entry render
      await tester.ensureVisible(find.text('Notes & Journal'));
      await tester.tap(find.text('Notes & Journal'));
      await _pumpUntilFound(tester, find.text('Hub Unified Note'));
      await _pumpUntilFound(tester, find.text('Unified Hub tabs and filters'));

      expect(find.text('Hub Unified Note'), findsOneWidget);
      expect(find.text('Unified Hub tabs and filters'), findsOneWidget);
    },
  );
}
