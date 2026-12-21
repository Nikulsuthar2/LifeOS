import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/design_system.dart';
import '../providers/gamification_provider.dart';
import '../repositories/gamification_repository.dart';

class GamificationScreen extends ConsumerWidget {
  const GamificationScreen({super.key});

  void _showAdjustXpDialog(BuildContext context, WidgetRef ref) {
    final amountCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Adjust Life XP'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('adjust_xp_amount_field'),
              controller: amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'XP Change (e.g. 20 or -15)',
                hintText: 'Use negative to deduct mistaken XP',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('adjust_xp_reason_field'),
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason',
                hintText: 'e.g. Correcting accidental completion',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            key: const Key('adjust_xp_save_btn'),
            onPressed: () async {
              final delta = int.tryParse(amountCtrl.text.trim());
              if (delta == null || delta == 0) return;
              await ref.read(gamificationRepositoryProvider).adjustXp(delta, reasonCtrl.text);
              ref.invalidate(gamificationProfileProvider);
              ref.invalidate(gamificationXpLogsProvider);
              ref.invalidate(dailyLifeScoreProvider);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final profileAsync = ref.watch(gamificationProfileProvider);
    final badgesAsync = ref.watch(gamificationBadgesProvider);
    final logsAsync = ref.watch(gamificationXpLogsProvider);
    final lifeScoreAsync = ref.watch(dailyLifeScoreProvider);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        title: Text('Life XP & Progress', style: AppTypography.title(color: textPrimary)),
        actions: [
          TextButton(
            key: const Key('gamification_adjust_xp_btn'),
            onPressed: () => _showAdjustXpDialog(context, ref),
            child: Text('Adjust XP', style: AppTypography.caption(color: primary)),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: RefreshIndicator(
        color: primary,
        onRefresh: () async {
          ref.invalidate(gamificationProfileProvider);
          ref.invalidate(gamificationBadgesProvider);
          ref.invalidate(gamificationXpLogsProvider);
          ref.invalidate(dailyLifeScoreProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            AppSpacing.md,
            AppSpacing.screenHorizontal,
            AppSpacing.xxxl,
          ),
          children: [
            // 1. Level & XP Hero Card
            profileAsync.when(
              data: (profile) => AppCard(
                accentEdgeColor: primary,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${profile.currentLevel}',
                              style: AppTypography.tabular(AppTypography.title(color: primary)),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(profile.rankTitle, style: AppTypography.title(color: textPrimary)),
                              Text(
                                'Level ${profile.currentLevel} • ${profile.totalXp} Total XP • Today Score: ${lifeScoreAsync.value ?? 0}',
                                style: AppTypography.tabular(AppTypography.caption(color: textSecondary)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: LinearProgressIndicator(
                        value: profile.levelProgress,
                        minHeight: 6,
                        backgroundColor: border,
                        valueColor: AlwaysStoppedAnimation<Color>(primary),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${profile.currentXp} / ${profile.targetXp} XP to Lv ${profile.currentLevel + 1}',
                          style: AppTypography.tabular(AppTypography.caption(color: textSecondary)),
                        ),
                        Text(
                          '${profile.streakFreezes} freezes',
                          style: AppTypography.tabular(AppTypography.caption(color: primary)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: AppSpacing.md),

            // 2. How XP & Life Score Work (Purpose & Transparency)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('How XP & Life Score Work', style: AppTypography.title(color: textPrimary)),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'XP tracks your long-term consistency across LifeOS (100 XP = 1 Level). '
                    'Complete tasks (+15 XP), daily habits (+10 XP), focus sessions (+25 XP), or reflections (+20 XP). '
                    'If XP was awarded by mistake, tap Adjust XP above or delete any log entry below.',
                    style: AppTypography.caption(color: textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 3. Badges
            const SectionHeader(title: 'Badges'),
            badgesAsync.when(
              data: (badges) {
                if (badges.isEmpty) return const SizedBox.shrink();
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1.5,
                    crossAxisSpacing: AppSpacing.md,
                    mainAxisSpacing: AppSpacing.md,
                  ),
                  itemCount: badges.length,
                  itemBuilder: (context, index) {
                    final badge = badges[index];
                    final unlocked = badge.isUnlocked;
                    return AppCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            unlocked ? Icons.verified_rounded : Icons.lock_outline_rounded,
                            size: 20,
                            color: unlocked ? primary : textSecondary,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            badge.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.body(color: textPrimary),
                          ),
                          Text(
                            badge.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption(color: textSecondary),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 4. Recent XP History (with Revert/Delete action)
            const SectionHeader(title: 'Recent XP Log'),
            logsAsync.when(
              data: (logs) {
                if (logs.isEmpty) {
                  return AppCard(
                    child: AppEmptyState(
                      icon: Icons.bolt_outlined,
                      message: 'No XP history yet.',
                      actionLabel: 'Adjust XP',
                      onAction: () => _showAdjustXpDialog(context, ref),
                    ),
                  );
                }
                return AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  child: Column(
                    children: [
                      for (int i = 0; i < logs.length; i++) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: (logs[i].amount >= 0 ? AppColors.success : AppColors.danger)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(AppRadius.pill),
                                ),
                                child: Text(
                                  '${logs[i].amount >= 0 ? '+' : ''}${logs[i].amount}',
                                  style: AppTypography.tabular(
                                    AppTypography.caption(
                                      color: logs[i].amount >= 0 ? AppColors.success : AppColors.danger,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      logs[i].reason,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.body(color: textPrimary),
                                    ),
                                    Text(
                                      '${logs[i].sourceModule} • ${DateFormat('MMM d, h:mm a').format(logs[i].createdAt)}',
                                      style: AppTypography.caption(color: textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                key: Key('xp_log_delete_${logs[i].id}'),
                                tooltip: 'Revert XP entry',
                                icon: Icon(Icons.delete_outline_rounded, size: 18, color: textSecondary),
                                onPressed: () async {
                                  await ref.read(gamificationRepositoryProvider).deleteXpLog(logs[i].id);
                                  ref.invalidate(gamificationProfileProvider);
                                  ref.invalidate(gamificationXpLogsProvider);
                                  ref.invalidate(dailyLifeScoreProvider);
                                },
                              ),
                            ],
                          ),
                        ),
                        if (i < logs.length - 1) Divider(height: 1, thickness: 1, color: border),
                      ],
                    ],
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
