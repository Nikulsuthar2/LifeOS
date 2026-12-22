import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/knowledge_hub.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/empty_state.dart';
import '../providers/knowledge_hub_provider.dart';
import '../repositories/knowledge_hub_repository.dart';
import 'hub_item_card.dart';
import 'hub_move_actions.dart';
import 'quick_capture_hub_sheet.dart';

/// 03_The Vault: Unlimited library organized by customizable Topic Categories,
/// full-text search (title, takeawayNote, tags), and mediaType/topic filters.
class VaultZoneView extends ConsumerStatefulWidget {
  const VaultZoneView({super.key});

  @override
  ConsumerState<VaultZoneView> createState() => _VaultZoneViewState();
}

class _VaultZoneViewState extends ConsumerState<VaultZoneView> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showAddCategoryDialog() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Topic Category'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g., Philosophy & History'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (name != null && name.isNotEmpty) {
      if (!mounted) return;
      final cats = ref.read(hubTopicCategoriesProvider).value ?? [];
      final colorValue = Theme.of(context).colorScheme.primary.toARGB32();
      await ref.read(knowledgeHubRepositoryProvider).insertTopicCategory(
            HubTopicCategory(
              id: const Uuid().v4(),
              name: name,
              color: colorValue,
              position: cats.length,
            ),
          );
      invalidateKnowledgeHub(ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    final categoriesAsync = ref.watch(hubTopicCategoriesProvider);
    final vaultAsync = ref.watch(vaultHubItemsProvider);
    final selectedTopic = ref.watch(vaultTopicFilterProvider);
    final selectedMedia = ref.watch(vaultMediaFilterProvider);
    final activeSeason = ref.watch(activeSeasonProvider).value;

    return Column(
      children: [
        // Search Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 6),
          child: TextField(
            controller: _searchController,
            onChanged: (val) => ref.read(vaultSearchQueryProvider.notifier).state = val,
            decoration: InputDecoration(
              hintText: 'Search title, takeaway notes, or tags...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        ref.read(vaultSearchQueryProvider.notifier).state = '';
                      },
                    )
                  : null,
            ),
          ),
        ),

        // Topic & Media Type Dropdowns
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 4),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: categoriesAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (cats) {
                    final allTopics = ['All', ...cats.map((c) => c.name)];
                    final currentTopic = allTopics.contains(selectedTopic) ? selectedTopic : 'All';
                    return DropdownButtonFormField<String>(
                      initialValue: currentTopic,
                      isDense: true,
                      decoration: InputDecoration(
                        labelText: 'Topic',
                        filled: true,
                        fillColor: isDark ? AppColors.darkCard : Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                          ),
                        ),
                      ),
                      items: allTopics
                          .map((t) => DropdownMenuItem(
                                value: t,
                                child: Text(t == 'All' ? 'All Topics' : t, style: const TextStyle(fontSize: 12.5)),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) ref.read(vaultTopicFilterProvider.notifier).state = val;
                      },
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<HubMediaType?>(
                  initialValue: selectedMedia,
                  isDense: true,
                  decoration: InputDecoration(
                    labelText: 'Type',
                    filled: true,
                    fillColor: isDark ? AppColors.darkCard : Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      ),
                    ),
                  ),
                  items: [
                    const DropdownMenuItem<HubMediaType?>(
                      value: null,
                      child: Text('All Types', style: TextStyle(fontSize: 12.5)),
                    ),
                    ...HubMediaType.values.map(
                      (m) => DropdownMenuItem<HubMediaType?>(
                        value: m,
                        child: Text(m.label, style: const TextStyle(fontSize: 12.5)),
                      ),
                    ),
                  ],
                  onChanged: (val) => ref.read(vaultMediaFilterProvider.notifier).state = val,
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Add Topic Category',
                icon: Icon(Icons.create_new_folder_outlined, color: primary, size: 20),
                onPressed: _showAddCategoryDialog,
              ),
            ],
          ),
        ),

        // Quick Add to Vault (Bucket List / Watchlist / Reference)
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 4, AppSpacing.lg, 4),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => QuickCaptureHubSheet.show(
                    context,
                    initialZone: HubZone.vault,
                    initialMediaType: HubMediaType.bucket,
                  ),
                  icon: const Icon(Icons.explore_outlined, size: 16),
                  label: const Text('Add Bucket List', style: TextStyle(fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => QuickCaptureHubSheet.show(
                    context,
                    initialZone: HubZone.vault,
                    initialMediaType: HubMediaType.watchlist,
                  ),
                  icon: const Icon(Icons.movie_outlined, size: 16),
                  label: const Text('Add Watchlist', style: TextStyle(fontSize: 12.5)),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 4),

        // Vault Results
        Expanded(
          child: vaultAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (items) {
              if (items.isEmpty) {
                return EmptyState(
                  icon: Icons.folder_special_rounded,
                  title: 'No Vault Items Found',
                  message: 'Add Bucket List goals, Watchlist items, or long-term references.',
                  buttonText: 'Add to Vault',
                  onButtonPressed: () => QuickCaptureHubSheet.show(
                    context,
                    initialZone: HubZone.vault,
                    initialMediaType: HubMediaType.bucket,
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, 100),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return HubItemCard(
                    item: item,
                    onTap: () => QuickCaptureHubSheet.show(context, existingItem: item),
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) async {
                        final repo = ref.read(knowledgeHubRepositoryProvider);
                        if (action == 'active') {
                          await HubMoveActions.promptEnergyModeAndActivate(
                            context: context,
                            ref: ref,
                            item: item,
                            seasonId: activeSeason?.id,
                          );
                        } else if (action == 'waiting') {
                          await repo.moveItem(item: item, targetZone: HubZone.waitingRoom);
                          invalidateKnowledgeHub(ref);
                        } else if (action == 'topic') {
                          await HubMoveActions.promptTopicAndFileToVault(
                            context: context,
                            ref: ref,
                            item: item,
                          );
                        } else if (action == 'archive') {
                          await repo.moveItem(
                            item: item,
                            targetZone: HubZone.archive,
                            markCompleted: true,
                          );
                          invalidateKnowledgeHub(ref);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'active', child: Text('Move to Active')),
                        PopupMenuItem(value: 'waiting', child: Text('Move to Waiting Room')),
                        PopupMenuItem(value: 'topic', child: Text('Change Topic')),
                        PopupMenuItem(value: 'archive', child: Text('Archive')),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
