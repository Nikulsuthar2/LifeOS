import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/knowledge_hub.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/empty_state.dart';
import '../providers/knowledge_hub_provider.dart';
import '../repositories/knowledge_hub_repository.dart';
import '../screens/weekly_reset_triage_screen.dart';
import 'hub_item_card.dart';
import 'hub_move_actions.dart';
import 'quick_capture_hub_sheet.dart';

class InboxZoneView extends ConsumerWidget {
  const InboxZoneView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
        ? const Color(0xFF141416)
        : Colors.white;

    final inboxAsync = ref.watch(inboxHubItemsProvider);
    final activeSeason = ref.watch(activeSeasonProvider).value;

    return inboxAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (items) {
        if (items.isEmpty) {
          return EmptyState(
            icon: Icons.inbox_rounded,
            title: '00 Inbox is Clear',
            message: 'Use 5-Second Capture to dump links, reels, books, or project ideas without breaking focus.',
            buttonText: 'Quick Capture',
            onButtonPressed: () => QuickCaptureHubSheet.show(context),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 100),
          itemCount: items.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: primary.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.cleaning_services_rounded, color: primary, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Weekly Reset Triage',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                            ),
                          ),
                          Text(
                            '${items.length} item(s) waiting to be sorted',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: () => WeeklyResetTriageScreen.open(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: onPrimary,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      ),
                      child: Text('Triage', style: TextStyle(fontWeight: FontWeight.w700, color: onPrimary)),
                    ),
                  ],
                ),
              );
            }

            final item = items[index - 1];
            return HubItemCard(
              item: item,
              onTap: () => QuickCaptureHubSheet.show(context, existingItem: item),
              trailing: PopupMenuButton<String>(
                onSelected: (action) async {
                  if (action == 'active') {
                    await HubMoveActions.promptEnergyModeAndActivate(
                      context: context,
                      ref: ref,
                      item: item,
                      seasonId: activeSeason?.id,
                    );
                  } else if (action == 'waiting') {
                    await ref.read(knowledgeHubRepositoryProvider).moveItem(
                          item: item,
                          targetZone: HubZone.waitingRoom,
                        );
                    invalidateKnowledgeHub(ref);
                  } else if (action == 'vault') {
                    await HubMoveActions.promptTopicAndFileToVault(
                      context: context,
                      ref: ref,
                      item: item,
                    );
                  } else if (action == 'archive') {
                    await ref.read(knowledgeHubRepositoryProvider).moveItem(
                          item: item,
                          targetZone: HubZone.archive,
                          markCompleted: true,
                        );
                    invalidateKnowledgeHub(ref);
                  } else if (action == 'delete') {
                    await ref.read(knowledgeHubRepositoryProvider).deleteItem(item.id);
                    invalidateKnowledgeHub(ref);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'active', child: Text('Move to Active')),
                  PopupMenuItem(value: 'waiting', child: Text('Move to Waiting Room')),
                  PopupMenuItem(value: 'vault', child: Text('File to Vault')),
                  PopupMenuItem(value: 'archive', child: Text('Archive')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
