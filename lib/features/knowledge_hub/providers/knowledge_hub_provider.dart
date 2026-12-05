import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/knowledge_hub.dart';
import '../repositories/knowledge_hub_repository.dart';

final activeSeasonProvider = FutureProvider<HubSeason?>((ref) async {
  return ref.watch(knowledgeHubRepositoryProvider).getActiveSeason();
});

final archivedSeasonsProvider = FutureProvider<List<HubSeason>>((ref) async {
  return ref.watch(knowledgeHubRepositoryProvider).getArchivedSeasons();
});

final hubTopicCategoriesProvider = FutureProvider<List<HubTopicCategory>>((ref) async {
  return ref.watch(knowledgeHubRepositoryProvider).getTopicCategories();
});

final allHubItemsProvider = FutureProvider<List<HubItem>>((ref) async {
  return ref.watch(knowledgeHubRepositoryProvider).getAllItems();
});

final inboxHubItemsProvider = FutureProvider<List<HubItem>>((ref) async {
  return ref.watch(knowledgeHubRepositoryProvider).getItemsByZone(HubZone.inbox);
});

final activeHubItemsProvider = FutureProvider<List<HubItem>>((ref) async {
  return ref.watch(knowledgeHubRepositoryProvider).getItemsByZone(HubZone.active);
});

final waitingRoomHubItemsProvider = FutureProvider<List<HubItem>>((ref) async {
  return ref.watch(knowledgeHubRepositoryProvider).getItemsByZone(HubZone.waitingRoom);
});

final archiveHubItemsProvider = FutureProvider<List<HubItem>>((ref) async {
  return ref.watch(knowledgeHubRepositoryProvider).getItemsByZone(HubZone.archive);
});

class VaultSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  @override
  set state(String val) => super.state = val;
}

final vaultSearchQueryProvider =
    NotifierProvider<VaultSearchQueryNotifier, String>(VaultSearchQueryNotifier.new);

class VaultMediaFilterNotifier extends Notifier<HubMediaType?> {
  @override
  HubMediaType? build() => null;

  @override
  set state(HubMediaType? val) => super.state = val;
}

final vaultMediaFilterProvider =
    NotifierProvider<VaultMediaFilterNotifier, HubMediaType?>(VaultMediaFilterNotifier.new);

class VaultTopicFilterNotifier extends Notifier<String> {
  @override
  String build() => 'All';

  @override
  set state(String val) => super.state = val;
}

final vaultTopicFilterProvider =
    NotifierProvider<VaultTopicFilterNotifier, String>(VaultTopicFilterNotifier.new);

final vaultHubItemsProvider = FutureProvider<List<HubItem>>((ref) async {
  final repo = ref.watch(knowledgeHubRepositoryProvider);
  final query = ref.watch(vaultSearchQueryProvider);
  final mediaType = ref.watch(vaultMediaFilterProvider);
  final topic = ref.watch(vaultTopicFilterProvider);
  return repo.searchVault(
    query: query,
    mediaType: mediaType,
    topicCategory: topic,
  );
});

void invalidateKnowledgeHub(WidgetRef ref) {
  ref.invalidate(activeSeasonProvider);
  ref.invalidate(archivedSeasonsProvider);
  ref.invalidate(hubTopicCategoriesProvider);
  ref.invalidate(allHubItemsProvider);
  ref.invalidate(inboxHubItemsProvider);
  ref.invalidate(activeHubItemsProvider);
  ref.invalidate(waitingRoomHubItemsProvider);
  ref.invalidate(vaultHubItemsProvider);
  ref.invalidate(archiveHubItemsProvider);
}
