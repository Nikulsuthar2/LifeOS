import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/knowledge_hub.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/design_system.dart';
import '../../../core/widgets/empty_state.dart';
import '../providers/knowledge_hub_provider.dart';
import '../repositories/knowledge_hub_repository.dart';
import 'hub_item_card.dart';
import 'hub_move_actions.dart';
import 'quick_capture_hub_sheet.dart';

/// 01_Active Workbench: Organized strictly by Energy Mode (Deep Focus vs Light/Recharge).
/// Topic subfolders are intentionally omitted; topic categories render as badges only.
class ActiveZoneView extends ConsumerStatefulWidget {
  const ActiveZoneView({super.key});

  @override
  ConsumerState<ActiveZoneView> createState() => _ActiveZoneViewState();
}

class _ActiveZoneViewState extends ConsumerState<ActiveZoneView> {
  String _energyFilter = 'all'; // 'all' | 'deep' | 'light'

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeAsync = ref.watch(activeHubItemsProvider);

    return activeAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (items) {
        final deepFocus = items
            .where((i) => i.energyMode == null || i.energyMode == HubEnergyMode.deepFocus)
            .toList();
        final lightRecharge = items
            .where((i) => i.energyMode == HubEnergyMode.lightRecharge)
            .toList();

        final deepProjects = deepFocus.where((i) => i.mediaType == HubMediaType.project).length;
        final deepBooks = deepFocus.where((i) => i.mediaType == HubMediaType.book).length;
        final deepVideos = deepFocus.where((i) => i.mediaType == HubMediaType.video).length;
        final lightBooks = lightRecharge.where((i) => i.mediaType == HubMediaType.book).length;

        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.bolt_rounded,
            title: 'Active Workbench Empty',
            message: 'Promote items from 00 Inbox or 02 Waiting Room into Deep Focus or Light / Recharge.',
            buttonText: 'Capture Item',
            onButtonPressed: () => QuickCaptureHubSheet.show(context),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.sm,
            AppSpacing.screenHorizontal,
            100,
          ),
          children: [
            AppFilterChipRow(
              children: [
                AppFilterChip(
                  label: 'All (${items.length})',
                  selected: _energyFilter == 'all',
                  onTap: () => setState(() => _energyFilter = 'all'),
                ),
                AppFilterChip(
                  label: 'Deep Focus (${deepFocus.length})',
                  selected: _energyFilter == 'deep',
                  onTap: () => setState(() => _energyFilter = 'deep'),
                ),
                AppFilterChip(
                  label: 'Light Recharge (${lightRecharge.length})',
                  selected: _energyFilter == 'light',
                  onTap: () => setState(() => _energyFilter = 'light'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            if (_energyFilter == 'all' || _energyFilter == 'deep') ...[
              SectionHeader(
                title: 'Deep Focus',
                actionLabel: 'Projects $deepProjects/2 • Book $deepBooks/1 • Video $deepVideos/1',
              ),
              if (deepFocus.isEmpty)
                _buildEmptySlotHint('No Deep Focus items active.', isDark)
              else
                ...deepFocus.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.cardGap),
                      child: _buildActiveItemCard(context, ref, item, isDark),
                    )),
              const SizedBox(height: AppSpacing.lg),
            ],

            if (_energyFilter == 'all' || _energyFilter == 'light') ...[
              SectionHeader(
                title: 'Light / Recharge',
                actionLabel: 'Book $lightBooks/1 • Casual ∞',
              ),
              if (lightRecharge.isEmpty)
                _buildEmptySlotHint('No Light / Recharge items active.', isDark)
              else
                ...lightRecharge.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.cardGap),
                      child: _buildActiveItemCard(context, ref, item, isDark),
                    )),
            ],
          ],
        );
      },
    );
  }

  Widget _buildEmptySlotHint(String text, bool isDark) {
    return AppCard(
      child: Text(
        text,
        style: AppTypography.caption(
          color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
        ),
      ),
    );
  }

  Widget _buildActiveItemCard(
    BuildContext context,
    WidgetRef ref,
    HubItem item,
    bool isDark,
  ) {
    return HubItemCard(
      item: item,
      showTopicBadge: true, // Topic displayed as badge only, never subfolders
      onTap: () => QuickCaptureHubSheet.show(context, existingItem: item),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: item.isCompleted,
            onChanged: (val) async {
              final completed = val ?? false;
              await ref.read(knowledgeHubRepositoryProvider).upsertItem(
                    item.copyWith(
                      isCompleted: completed,
                      completedAt: completed ? DateTime.now() : null,
                      clearCompletedAt: !completed,
                    ),
                  );
              invalidateKnowledgeHub(ref);
            },
          ),
          PopupMenuButton<String>(
            onSelected: (action) async {
              final repo = ref.read(knowledgeHubRepositoryProvider);
              if (action == 'swap_mode') {
                final targetMode = item.energyMode == HubEnergyMode.deepFocus
                    ? HubEnergyMode.lightRecharge
                    : HubEnergyMode.deepFocus;
                await HubMoveActions.moveToActiveWithEnforcement(
                  context: context,
                  ref: ref,
                  item: item,
                  energyMode: targetMode,
                  seasonId: item.seasonId,
                );
              } else if (action == 'waiting') {
                await repo.moveItem(item: item, targetZone: HubZone.waitingRoom);
                invalidateKnowledgeHub(ref);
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
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'swap_mode',
                child: Text(
                  item.energyMode == HubEnergyMode.deepFocus
                      ? 'Move to Light / Recharge'
                      : 'Move to Deep Focus',
                ),
              ),
              const PopupMenuItem(value: 'waiting', child: Text('Move to Waiting Room')),
              const PopupMenuItem(value: 'vault', child: Text('File to Vault')),
              const PopupMenuItem(value: 'archive', child: Text('Complete & Archive')),
            ],
          ),
        ],
      ),
    );
  }
}
