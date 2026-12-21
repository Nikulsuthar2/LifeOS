import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cosmic_widgets.dart';
import '../providers/gamification_provider.dart';
import '../screens/gamification_screen.dart';

class UnifiedLifeScoreHeatmapCard extends ConsumerWidget {
  const UnifiedLifeScoreHeatmapCard({super.key});

  Color _getHeatmapColor(int count, bool isDark) {
    if (count == 0) {
      return isDark ? const Color(0xFF232338) : const Color(0xFFE5E7EB);
    } else if (count <= 2) {
      return const Color(0xFF86EFAC);
    } else if (count <= 5) {
      return const Color(0xFF22C55E);
    } else {
      return const Color(0xFF15803D);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final lifeScoreAsync = ref.watch(dailyLifeScoreProvider);
    final heatmapAsync = ref.watch(activityHeatmapProvider);
    final profileAsync = ref.watch(gamificationProfileProvider);

    return CosmicCard(
      padding: EdgeInsets.zero,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (ctx) => const GamificationScreen()),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Elevated Header Strip matching other Dashboard CosmicCards
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCardElevated : const Color(0xFFF5F5FA),
              border: Border(
                bottom: BorderSide(
                  color: isDark ? Colors.white.withValues(alpha: 0.06) : AppColors.lightBorder,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.insights_rounded, size: 18, color: primary),
                const SizedBox(width: 9),
                Text(
                  'Daily Life Score',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
                const Spacer(),
                profileAsync.when(
                  data: (profile) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'LVL ${profile.currentLevel}',
                      style: TextStyle(
                        color: primary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                ),
              ],
            ),
          ),

          // Card Body
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    lifeScoreAsync.when(
                      data: (score) => CosmicProgressRing(
                        progress: score / 100,
                        size: 56,
                        strokeWidth: 6,
                        gradientColors: [AppColors.cosmicIndigoGlow, primary],
                        center: Text(
                          '$score%',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                          ),
                        ),
                      ),
                      loading: () => const SizedBox(
                        width: 56,
                        height: 56,
                        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                      error: (_, _) => const SizedBox(
                        width: 56,
                        height: 56,
                        child: Icon(Icons.speed_rounded),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          profileAsync.when(
                            data: (p) => Text(
                              p.rankTitle,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                              ),
                            ),
                            loading: () => const SizedBox.shrink(),
                            error: (_, _) => const SizedBox.shrink(),
                          ),
                          const SizedBox(height: 3),
                          profileAsync.when(
                            data: (p) => Text(
                              '${p.currentXp}/${p.targetXp} XP • ${p.streakFreezes} Streak Freezes ❄',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                              ),
                            ),
                            loading: () => const SizedBox.shrink(),
                            error: (_, _) => const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'CONSISTENCY GRID (12 WEEKS)',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                      ),
                    ),
                    Text(
                      'Details →',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                heatmapAsync.when(
                  data: (data) {
                    final daysList = data.entries.toList().reversed.toList();
                    final totalDays = daysList.length;
                    final weeksCount = (totalDays / 7).ceil();

                    return Column(
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            const gap = 4.0;
                            final cellSize = ((constraints.maxWidth - (weeksCount - 1) * gap) / weeksCount)
                                .clamp(8.0, 28.0);
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(weeksCount, (weekIdx) {
                                return Column(
                                  children: List.generate(7, (dayIdx) {
                                    final itemIdx = weekIdx * 7 + dayIdx;
                                    if (itemIdx >= totalDays) {
                                      return SizedBox(width: cellSize, height: cellSize);
                                    }
                                    final count = daysList[itemIdx].value;
                                    return Container(
                                      margin: EdgeInsets.only(bottom: dayIdx < 6 ? gap : 0),
                                      width: cellSize,
                                      height: cellSize,
                                      decoration: BoxDecoration(
                                        color: _getHeatmapColor(count, isDark),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    );
                                  }),
                                );
                              }),
                            );
                          },
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              'Less ',
                              style: TextStyle(
                                fontSize: 9.5,
                                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                              ),
                            ),
                            ...[0, 2, 4, 7].map((c) => Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: _getHeatmapColor(c, isDark),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                )),
                            Text(
                              ' More',
                              style: TextStyle(
                                fontSize: 9.5,
                                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                  loading: () => const SizedBox(
                    height: 80,
                    child: Center(child: CircularProgressIndicator(strokeWidth: 1.5)),
                  ),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
