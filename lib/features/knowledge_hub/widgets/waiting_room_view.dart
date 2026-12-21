import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/knowledge_hub.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/empty_state.dart';
import '../providers/knowledge_hub_provider.dart';
import '../repositories/knowledge_hub_repository.dart';
import 'hub_item_card.dart';
import 'hub_move_actions.dart';
import 'quick_capture_hub_sheet.dart';

/// 02_Waiting Room: Ranked Up-Next queue with drag-and-drop & up/down priority buttons,
/// plus soft cap warnings (3 Projects, 3 Books, 5 Videos/Articles).
class WaitingRoomView extends ConsumerWidget {
  const WaitingRoomView({super.key});

  Future<void> _moveOrder(WidgetRef ref, List<HubItem> items, int oldIndex, int newIndex) async {
    final mutable = List<HubItem>.from(items);
    if (newIndex > oldIndex) newIndex--;
    final moved = mutable.removeAt(oldIndex);
    mutable.insert(newIndex, moved);
    await ref.read(knowledgeHubRepositoryProvider).reorderWaitingRoom(mutable);
    invalidateKnowledgeHub(ref);
  }

  Future<void> _nudge(WidgetRef ref, List<HubItem> items, int index, int delta) async {
    final target = index + delta;
    if (target < 0 || target >= items.length) return;
    final mutable = List<HubItem>.from(items);
    final item = mutable.removeAt(index);
    mutable.insert(target, item);
    await ref.read(knowledgeHubRepositoryProvider).reorderWaitingRoom(mutable);
    invalidateKnowledgeHub(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final waitingAsync = ref.watch(waitingRoomHubItemsProvider);
    final activeSeason = ref.watch(activeSeasonProvider).value;

    return waitingAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (items) {
        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.queue_rounded,
            title: 'Waiting Room Empty',
            message: 'Queue your next ranked projects, books, and videos here without crowding Active.',
            buttonText: 'Capture Item',
            onButtonPressed: () => QuickCaptureHubSheet.show(context),
          );
        }

        final warnings = KnowledgeHubRepository.computeWaitingRoomWarnings(items);

        return Column(
          children: [
            if (warnings.hasAnyWarning)
              Container(
                margin: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _buildWarningText(warnings),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ReorderableListView.builder(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 100),
                itemCount: items.length,
                onReorderItem: (oldIndex, newIndex) => _moveOrder(ref, items, oldIndex, newIndex),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return Padding(
                    key: ValueKey(item.id),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: HubItemCard(
                      item: item,
                      onTap: () => QuickCaptureHubSheet.show(context, existingItem: item),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '#${index + 1}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                            visualDensity: VisualDensity.compact,
                            onPressed: index > 0 ? () => _nudge(ref, items, index, -1) : null,
                          ),
                          IconButton(
                            icon: const Icon(Icons.arrow_downward_rounded, size: 18),
                            visualDensity: VisualDensity.compact,
                            onPressed: index < items.length - 1 ? () => _nudge(ref, items, index, 1) : null,
                          ),
                          PopupMenuButton<String>(
                            onSelected: (action) async {
                              final repo = ref.read(knowledgeHubRepositoryProvider);
                              if (action == 'activate') {
                                await HubMoveActions.promptEnergyModeAndActivate(
                                  context: context,
                                  ref: ref,
                                  item: item,
                                  seasonId: activeSeason?.id,
                                );
                              } else if (action == 'vault') {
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
                              PopupMenuItem(value: 'activate', child: Text('Promote to Active')),
                              PopupMenuItem(value: 'vault', child: Text('File to Vault')),
                              PopupMenuItem(value: 'archive', child: Text('Archive')),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  String _buildWarningText(WaitingRoomCapWarnings w) {
    final parts = <String>[];
    if (w.projectsOver) parts.add('Projects ${w.projectsCount}/3');
    if (w.booksOver) parts.add('Books ${w.booksCount}/3');
    if (w.mediaOver) parts.add('Videos/Articles ${w.mediaCount}/5');
    return 'Soft cap exceeded (${parts.join(', ')}). Consider filing extras to 03 Vault.';
  }
}
