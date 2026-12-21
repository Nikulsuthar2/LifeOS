import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_os/core/database/app_database.dart';
import 'package:life_os/core/models/knowledge_hub.dart';
import 'package:life_os/features/knowledge_hub/providers/knowledge_hub_provider.dart';
import 'package:life_os/features/knowledge_hub/repositories/knowledge_hub_repository.dart';
import 'package:life_os/features/knowledge_hub/screens/knowledge_hub_screen.dart';
import 'package:life_os/features/knowledge_hub/widgets/one_in_one_out_dialog.dart';

void main() {
  late KnowledgeHubRepository repo;

  setUpAll(() async {
    await AppDatabase.instance.initForTest();
    repo = KnowledgeHubRepository();
  });

  group('3-Zone Knowledge & Project Hub Tests', () {
    test('Initial seed creates active season, 5 topic categories, and seeded hub items', () async {
      final season = await repo.getActiveSeason();
      expect(season, isNotNull);
      expect(season!.isActive, isTrue);

      final categories = await repo.getTopicCategories();
      expect(categories.length, greaterThanOrEqualTo(5));
      expect(categories.map((c) => c.name), containsAll([
        'Coding & AI',
        '3D & Design',
        'Content & Storytelling',
        'Tools & Utilities',
        'Someday Reading',
      ]));

      final active = await repo.getItemsByZone(HubZone.active);
      expect(active, isNotEmpty);
    });

    test('Active WIP slot enforcement detects full Deep Focus Book slot and swaps atomically', () async {
      // Seed already has 1 Deep Focus Book (res_001). Check slot status for another book.
      final slotStatus = await repo.checkActiveSlot(HubEnergyMode.deepFocus, HubMediaType.book);
      expect(slotStatus.cap, 1);
      expect(slotStatus.isFull, isTrue);
      expect(slotStatus.occupants.length, 1);

      final incomingBook = HubItem(
        id: 'book_new_01',
        title: 'Clean Architecture',
        mediaType: HubMediaType.book,
        zone: HubZone.waitingRoom,
        topicCategory: 'Coding & AI',
      );
      await repo.upsertItem(incomingBook);

      await repo.swapAndMoveToActive(
        incoming: incomingBook,
        outgoing: slotStatus.occupants.first,
        targetMode: HubEnergyMode.deepFocus,
        outgoingDestination: HubZone.waitingRoom,
      );

      final activeBooks = (await repo.getItemsByZone(HubZone.active))
          .where((i) => i.energyMode == HubEnergyMode.deepFocus && i.mediaType == HubMediaType.book)
          .toList();
      expect(activeBooks.length, 1);
      expect(activeBooks.first.id, 'book_new_01');

      final waiting = await repo.getItemsByZone(HubZone.waitingRoom);
      expect(waiting.any((i) => i.id == slotStatus.occupants.first.id), isTrue);
    });

    test('Waiting Room soft cap warning triggers when Projects > 3', () {
      final items = List.generate(
        4,
        (i) => HubItem(
          id: 'p_$i',
          title: 'Project $i',
          mediaType: HubMediaType.project,
          zone: HubZone.waitingRoom,
        ),
      );
      final warnings = KnowledgeHubRepository.computeWaitingRoomWarnings(items);
      expect(warnings.projectsOver, isTrue);
      expect(warnings.hasAnyWarning, isTrue);
    });

    test('Vault search matches title, takeawayNote, and tags with topic and media filters', () async {
      final vaultItem = HubItem(
        id: 'vault_search_1',
        title: 'Shader Graph Masterclass',
        mediaType: HubMediaType.video,
        zone: HubZone.vault,
        topicCategory: '3D & Design',
        tags: ['shaders', 'blender'],
        takeawayNote: 'Procedural noise node setups',
      );
      await repo.upsertItem(vaultItem);

      final byTag = await repo.searchVault(query: 'shaders');
      expect(byTag.any((i) => i.id == 'vault_search_1'), isTrue);

      final byNote = await repo.searchVault(query: 'Procedural noise', topicCategory: '3D & Design');
      expect(byNote.any((i) => i.id == 'vault_search_1'), isTrue);

      final wrongType = await repo.searchVault(
        query: 'shaders',
        mediaType: HubMediaType.book,
      );
      expect(wrongType.any((i) => i.id == 'vault_search_1'), isFalse);
    });

    test('Finish Season archives season and moves completed active items to archive', () async {
      final season = HubSeason(
        id: 'season_finish_test',
        title: 'Test Finish Season',
        startDate: DateTime.now().subtract(const Duration(days: 14)),
        endDate: DateTime.now(),
        mainFocus: 'Main Project',
        sideActivity: 'Sketching',
      );
      await repo.upsertSeason(season);

      final doneActive = HubItem(
        id: 'active_done_1',
        title: 'Completed Active Project',
        mediaType: HubMediaType.project,
        zone: HubZone.active,
        energyMode: HubEnergyMode.deepFocus,
        seasonId: season.id,
        isCompleted: true,
        completedAt: DateTime.now(),
      );
      await repo.upsertItem(doneActive);

      await repo.finishSeason(seasonId: season.id);

      final archivedSeasons = await repo.getArchivedSeasons();
      expect(archivedSeasons.any((s) => s.id == season.id), isTrue);

      final archivedItems = await repo.getItemsByZone(HubZone.archive);
      expect(archivedItems.any((i) => i.id == 'active_done_1'), isTrue);
    });

    testWidgets('KnowledgeHubScreen renders Season header and 5 zone tabs', (tester) async {
      final mockSeason = HubSeason(
        id: 's_1',
        title: 'Season 01: Systems',
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 21)),
        mainFocus: 'LifeOS App',
        sideActivity: 'Blender',
      );
      final mockActive = [
        HubItem(
          id: 'a_1',
          title: 'Designing Data-Intensive Applications',
          mediaType: HubMediaType.book,
          zone: HubZone.active,
          energyMode: HubEnergyMode.deepFocus,
          topicCategory: 'Coding & AI',
          progress: 'Chapter 2',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activeSeasonProvider.overrideWith((ref) async => mockSeason),
            archivedSeasonsProvider.overrideWith((ref) async => []),
            hubTopicCategoriesProvider.overrideWith((ref) async => []),
            inboxHubItemsProvider.overrideWith((ref) async => []),
            activeHubItemsProvider.overrideWith((ref) async => mockActive),
            waitingRoomHubItemsProvider.overrideWith((ref) async => []),
            vaultHubItemsProvider.overrideWith((ref) async => []),
            archiveHubItemsProvider.overrideWith((ref) async => []),
          ],
          child: const MaterialApp(
            home: KnowledgeHubScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hub'), findsOneWidget);
      expect(find.text('Season 01: Systems'), findsOneWidget);
      expect(find.textContaining('00 Inbox'), findsOneWidget);
      expect(find.textContaining('01 Active'), findsOneWidget);
      expect(find.textContaining('02 Waiting'), findsOneWidget);
      expect(find.text('03 Vault'), findsOneWidget);
      expect(find.text('Notes & Journal'), findsOneWidget);
      expect(find.byKey(const Key('hub_archive_filter_btn')), findsOneWidget);
      expect(find.text('Designing Data-Intensive Applications'), findsOneWidget);
    });

    testWidgets('OneInOneOutDialog displays occupants and destination options', (tester) async {
      final incoming = HubItem(
        id: 'in_1',
        title: 'New Book',
        mediaType: HubMediaType.book,
      );
      final occupant = HubItem(
        id: 'occ_1',
        title: 'Current Book',
        mediaType: HubMediaType.book,
        zone: HubZone.active,
        energyMode: HubEnergyMode.deepFocus,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: OneInOneOutDialog(
              incomingItem: incoming,
              targetMode: HubEnergyMode.deepFocus,
              cap: 1,
              occupants: [occupant],
            ),
          ),
        ),
      );

      expect(find.text('One-In, One-Out Limit'), findsOneWidget);
      expect(find.text('Current Book'), findsOneWidget);
      expect(find.text('Waiting Room'), findsOneWidget);
      expect(find.text('Archive'), findsOneWidget);
      expect(find.text('Swap & Activate'), findsOneWidget);
    });
  });
}
