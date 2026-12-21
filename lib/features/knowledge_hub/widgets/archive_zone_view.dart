import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/models/knowledge_hub.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/empty_state.dart';
import '../providers/knowledge_hub_provider.dart';
import '../repositories/knowledge_hub_repository.dart';
import 'hub_item_card.dart';
import 'hub_move_actions.dart';

/// 04_Archive: Restorable completed items and past Seasons.
class ArchiveZoneView extends ConsumerWidget {
  const ArchiveZoneView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final archiveAsync = ref.watch(archiveHubItemsProvider);
    final seasonsAsync = ref.watch(archivedSeasonsProvider);

    final items = archiveAsync.value ?? [];
    final pastSeasons = seasonsAsync.value ?? [];

    if (items.isEmpty && pastSeasons.isEmpty) {
      return const EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Archive is Empty',
        message: 'Completed projects, finished books, and past Seasons will appear here.',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 100),
      children: [
        if (pastSeasons.isNotEmpty) ...[
          Text(
            'PAST SEASONS (${pastSeasons.length})',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
            ),
          ),
          const SizedBox(height: 8),
          ...pastSeasons.map((s) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.flag_circle_rounded, size: 18, color: AppColors.success),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.title,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '${DateFormat('MMM d').format(s.startDate)} – ${DateFormat('MMM d').format(s.endDate)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Main: ${s.mainFocus}  •  Side: ${s.sideActivity}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: AppSpacing.md),
        ],

        if (items.isNotEmpty) ...[
          Text(
            'COMPLETED & ARCHIVED ITEMS (${items.length})',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
            ),
          ),
          const SizedBox(height: 8),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: HubItemCard(
                  item: item,
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) async {
                      final repo = ref.read(knowledgeHubRepositoryProvider);
                      if (action == 'waiting') {
                        await repo.moveItem(
                          item: item,
                          targetZone: HubZone.waitingRoom,
                          markCompleted: false,
                        );
                        invalidateKnowledgeHub(ref);
                      } else if (action == 'vault') {
                        await HubMoveActions.promptTopicAndFileToVault(
                          context: context,
                          ref: ref,
                          item: item,
                        );
                      } else if (action == 'inbox') {
                        await repo.moveItem(
                          item: item,
                          targetZone: HubZone.inbox,
                          markCompleted: false,
                        );
                        invalidateKnowledgeHub(ref);
                      } else if (action == 'delete') {
                        await repo.deleteItem(item.id);
                        invalidateKnowledgeHub(ref);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'waiting', child: Text('Restore to Waiting Room')),
                      PopupMenuItem(value: 'vault', child: Text('Restore to Vault')),
                      PopupMenuItem(value: 'inbox', child: Text('Restore to Inbox')),
                      PopupMenuItem(value: 'delete', child: Text('Delete Permanently')),
                    ],
                  ),
                ),
              )),
        ],
      ],
    );
  }
}
