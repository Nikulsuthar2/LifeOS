import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/cosmic_widgets.dart';
import '../../bucket_list/screens/bucket_list_screen.dart';
import '../../gamification/providers/gamification_provider.dart';
import '../../gamification/screens/gamification_screen.dart';
import '../../goals/screens/goals_screen.dart';
import '../../health/screens/health_screen.dart';
import '../../journal/screens/journal_screen.dart';
import '../../knowledge_hub/providers/knowledge_hub_provider.dart';
import '../../knowledge_hub/screens/knowledge_hub_screen.dart';
import '../../learning/screens/roadmaps_screen.dart';
import '../../notes/screens/notes_screen.dart';
import '../../projects/screens/projects_screen.dart';
import '../../routine/screens/routine_screen.dart';
import '../../settings/screens/settings_screen.dart';
import '../../skills/screens/skills_screen.dart';
import '../../tasks/screens/eisenhower_matrix_screen.dart';
import '../../track/focus/screens/focus_screen.dart';

class DashboardModulesDrawer extends ConsumerWidget {
  const DashboardModulesDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final profileAsync = ref.watch(gamificationProfileProvider);
    final hubInboxCount = ref.watch(inboxHubItemsProvider).value?.length ?? 0;

    return Drawer(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
          children: [
            // Header
            CosmicCard(
              padding: const EdgeInsets.all(14),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const GamificationScreen()));
              },
              child: Row(
                children: [
                  LifeOsLogoMark(size: 32, color: primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Life OS',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        profileAsync.when(
                          data: (p) => Text(
                            'Lv ${p.currentLevel} • ${p.rankTitle} (${p.currentXp} XP)',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                            ),
                          ),
                          loading: () => const SizedBox.shrink(),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            _buildGroupLabel('KNOWLEDGE & GROWTH', isDark),
            _buildItem(
              context: context,
              icon: CupertinoIcons.square_stack_3d_up_fill,
              color: primary,
              title: '3-Zone Knowledge Hub',
              badge: hubInboxCount > 0 ? '$hubInboxCount' : null,
              onTap: () => KnowledgeHubScreen.open(context),
              isDark: isDark,
            ),
            _buildItem(
              context: context,
              icon: CupertinoIcons.book,
              color: AppColors.accent,
              title: 'Learning & Skill Trees',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RoadmapsScreen())),
              isDark: isDark,
            ),
            _buildItem(
              context: context,
              icon: CupertinoIcons.flag,
              color: AppColors.high,
              title: 'Life Goals & Milestones',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalsScreen())),
              isDark: isDark,
            ),
            _buildItem(
              context: context,
              icon: CupertinoIcons.layers,
              color: const Color(0xFF6366F1),
              title: 'Project Management',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProjectsScreen())),
              isDark: isDark,
            ),
            _buildItem(
              context: context,
              icon: CupertinoIcons.bolt_horizontal_circle,
              color: const Color(0xFF8B5CF6),
              title: 'Polymath Skills',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SkillsScreen())),
              isDark: isDark,
            ),

            const SizedBox(height: AppSpacing.sm),
            _buildGroupLabel('PRODUCTIVITY & MIND', isDark),
            _buildItem(
              context: context,
              icon: CupertinoIcons.timer,
              color: primary,
              title: 'Focus & Pomodoro',
              onTap: () => FocusScreen.open(context),
              isDark: isDark,
            ),
            _buildItem(
              context: context,
              icon: CupertinoIcons.time,
              color: AppColors.warning,
              title: '24-Hour Routine',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RoutineScreen())),
              isDark: isDark,
            ),
            _buildItem(
              context: context,
              icon: CupertinoIcons.square_grid_2x2,
              color: AppColors.urgent,
              title: 'Eisenhower Matrix',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EisenhowerMatrixScreen())),
              isDark: isDark,
            ),
            _buildItem(
              context: context,
              icon: CupertinoIcons.doc_text,
              color: const Color(0xFF06B6D4),
              title: 'Notes & Knowledge',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotesScreen())),
              isDark: isDark,
            ),
            _buildItem(
              context: context,
              icon: CupertinoIcons.pencil_ellipsis_rectangle,
              color: AppColors.secondary,
              title: 'Journal & Reflection',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const JournalScreen())),
              isDark: isDark,
            ),
            _buildItem(
              context: context,
              icon: CupertinoIcons.star_circle,
              color: const Color(0xFFEC4899),
              title: 'Bucket List & Media',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BucketListScreen())),
              isDark: isDark,
            ),

            const SizedBox(height: AppSpacing.sm),
            _buildGroupLabel('HEALTH & SYSTEM', isDark),
            _buildItem(
              context: context,
              icon: CupertinoIcons.heart_fill,
              color: AppColors.urgent,
              title: 'Health Suite & Vitals',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HealthScreen())),
              isDark: isDark,
            ),
            _buildItem(
              context: context,
              icon: CupertinoIcons.settings,
              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
              title: 'Settings & Theme',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
              isDark: isDark,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupLabel(String label, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
        ),
      ),
    );
  }

  Widget _buildItem({
    required BuildContext context,
    required IconData icon,
    required Color color,
    required String title,
    String? badge,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return ListTile(
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: color),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
        ),
      ),
      trailing: badge != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badge,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
              ),
            )
          : null,
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }
}
