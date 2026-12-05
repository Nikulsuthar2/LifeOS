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
    final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
        ? const Color(0xFF141416)
        : Colors.white;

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

        // Topic Categories Chips + Add Category
        SizedBox(
          height: 40,
          child: categoriesAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (cats) => ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              children: [
                _buildFilterChip(
                  label: 'All Topics',
                  isSelected: selectedTopic == 'All',
                  onTap: () => ref.read(vaultTopicFilterProvider.notifier).state = 'All',
                  primary: primary,
                  onPrimary: onPrimary,
                  isDark: isDark,
                ),
                ...cats.map((c) => _buildFilterChip(
                      label: c.name,
                      isSelected: selectedTopic == c.name,
                      onTap: () => ref.read(vaultTopicFilterProvider.notifier).state = c.name,
                      primary: primary,
                      onPrimary: onPrimary,
                      isDark: isDark,
                    )),
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    avatar: Icon(Icons.add_rounded, size: 16, color: primary),
                    label: const Text('Topic', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    onPressed: _showAddCategoryDialog,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Media Type Filter Chips
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            children: [
              _buildFilterChip(
                label: 'All Types',
                isSelected: selectedMedia == null,
                onTap: () => ref.read(vaultMediaFilterProvider.notifier).state = null,
                primary: primary,
                onPrimary: onPrimary,
                isDark: isDark,
              ),
              ...HubMediaType.values.map((m) => _buildFilterChip(
                    label: m.label,
                    isSelected: selectedMedia == m,
                    onTap: () => ref.read(vaultMediaFilterProvider.notifier).state = m,
                    primary: primary,
                    onPrimary: onPrimary,
                    isDark: isDark,
                  )),
            ],
          ),
        ),

        const SizedBox(height: 6),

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
                  message: 'File long-term references from 00 Inbox or adjust your filters.',
                  buttonText: 'Quick Capture',
                  onButtonPressed: () => QuickCaptureHubSheet.show(context),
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

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required Color primary,
    required Color onPrimary,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6, top: 4, bottom: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          decoration: BoxDecoration(
            color: isSelected
                ? primary
                : (isDark ? const Color(0xFF1E1E22) : const Color(0xFFF4F4F6)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? primary
                  : (isDark ? const Color(0xFF2E2E34) : const Color(0xFFE4E4E7)),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSelected
                  ? onPrimary
                  : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
