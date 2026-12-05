import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/knowledge_hub.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../providers/knowledge_hub_provider.dart';
import '../repositories/knowledge_hub_repository.dart';
import '../widgets/hub_item_card.dart';
import '../widgets/hub_move_actions.dart';

/// Weekly Reset (Triage) view that steps through Inbox items one by one.
class WeeklyResetTriageScreen extends ConsumerStatefulWidget {
  const WeeklyResetTriageScreen({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const WeeklyResetTriageScreen()),
    );
  }

  @override
  ConsumerState<WeeklyResetTriageScreen> createState() => _WeeklyResetTriageScreenState();
}

class _WeeklyResetTriageScreenState extends ConsumerState<WeeklyResetTriageScreen> {
  int _processedCount = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
        ? const Color(0xFF141416)
        : Colors.white;

    final inboxAsync = ref.watch(inboxHubItemsProvider);
    final activeSeason = ref.watch(activeSeasonProvider).value;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Weekly Reset (Triage)'),
        centerTitle: true,
      ),
      body: inboxAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_outline_rounded, size: 64, color: AppColors.success),
                    const SizedBox(height: 16),
                    Text(
                      'Inbox Zero!',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _processedCount > 0
                          ? 'You triaged $_processedCount item(s) cleanly.'
                          : 'No items waiting in 00 Inbox.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () => Navigator.pop(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: onPrimary,
                      ),
                      child: const Text('Back to Hub'),
                    ),
                  ],
                ),
              ),
            );
          }

          final current = items.first;
          final totalRemaining = items.length;

          return Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$totalRemaining remaining in Inbox',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                    Text(
                      'Triaged: $_processedCount',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (_processedCount / (_processedCount + totalRemaining)).clamp(0.05, 1.0),
                    minHeight: 6,
                    backgroundColor: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Expanded(
                  child: SingleChildScrollView(
                    child: HubItemCard(item: current),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'DECIDE DESTINATION',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.bolt_rounded, size: 18),
                        label: const Text('Move to Active'),
                        style: FilledButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: onPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          final moved = await HubMoveActions.promptEnergyModeAndActivate(
                            context: context,
                            ref: ref,
                            item: current,
                            seasonId: activeSeason?.id,
                          );
                          if (moved && mounted) {
                            setState(() => _processedCount++);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.queue_rounded, size: 18),
                        label: const Text('Waiting Room'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          await ref.read(knowledgeHubRepositoryProvider).moveItem(
                                item: current,
                                targetZone: HubZone.waitingRoom,
                              );
                          invalidateKnowledgeHub(ref);
                          if (mounted) setState(() => _processedCount++);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.folder_special_rounded, size: 18),
                        label: const Text('File to Vault'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          final filed = await HubMoveActions.promptTopicAndFileToVault(
                            context: context,
                            ref: ref,
                            item: current,
                          );
                          if (filed && mounted) {
                            setState(() => _processedCount++);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.inventory_2_outlined, size: 18),
                        label: const Text('Archive'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          await ref.read(knowledgeHubRepositoryProvider).moveItem(
                                item: current,
                                targetZone: HubZone.archive,
                                markCompleted: true,
                              );
                          invalidateKnowledgeHub(ref);
                          if (mounted) setState(() => _processedCount++);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
