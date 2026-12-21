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

/// 01_Active Workbench: Organized strictly by Energy Mode (Deep Focus vs Light/Recharge).
/// Topic subfolders are intentionally omitted; topic categories render as badges only.
class ActiveZoneView extends ConsumerWidget {
  const ActiveZoneView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 100),
          children: [
            _buildEnergyHeader(
              title: 'DEEP FOCUS',
              subtitle: 'High-leverage building & deep study',
              icon: Icons.bolt_rounded,
              color: const Color(0xFF6366F1),
              meters: [
                'Projects $deepProjects/2',
                'Book $deepBooks/1',
                'Video/Course $deepVideos/1',
              ],
              isDark: isDark,
            ),
            const SizedBox(height: 10),
            if (deepFocus.isEmpty)
              _buildEmptySlotHint('No Deep Focus items active.', isDark)
            else
              ...deepFocus.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildActiveItemCard(context, ref, item, isDark),
                  )),

            const SizedBox(height: AppSpacing.lg),

            _buildEnergyHeader(
              title: 'LIGHT / RECHARGE',
              subtitle: 'Low-energy reading, casual videos & articles',
              icon: Icons.spa_rounded,
              color: const Color(0xFF10B981),
              meters: [
                'Book $lightBooks/1',
                'Casual Media ∞',
              ],
              isDark: isDark,
            ),
            const SizedBox(height: 10),
            if (lightRecharge.isEmpty)
              _buildEmptySlotHint('No Light / Recharge items active.', isDark)
            else
              ...lightRecharge.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildActiveItemCard(context, ref, item, isDark),
                  )),
          ],
        );
      },
    );
  }

  Widget _buildEnergyHeader({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required List<String> meters,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: color,
                ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: meters
                .map((m) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCardElevated : AppColors.lightSurface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: color.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        m,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                        ),
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySlotHint(String text, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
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
