import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/analytics/screens/analytics_screen.dart';
import '../../features/gamification/screens/gamification_screen.dart';
import '../../features/goals/screens/goals_screen.dart';
import '../../features/journal/screens/journal_screen.dart';
import '../../features/learning/screens/roadmaps_screen.dart';
import '../../features/notes/screens/notes_screen.dart';
import '../../features/projects/screens/projects_screen.dart';
import '../../features/routine/screens/routine_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/tasks/screens/eisenhower_matrix_screen.dart';
import '../../features/tasks/screens/tasks_screen.dart';
import '../../features/track/focus/screens/focus_screen.dart';
import '../../features/track/habits/screens/habits_screen.dart';
import '../../features/wheel_of_life/screens/wheel_of_life_screen.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/app_typography.dart';

/// Shared shadcn / iOS-style navigation drawer available on all 4 main tabs
/// so every LifeOS module and analytics page is always 1 tap away.
class AppModulesDrawer extends ConsumerWidget {
  const AppModulesDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Drawer(
      backgroundColor: bg,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xxl),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.sm),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(Icons.bolt_rounded, color: primary, size: 18),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text('LifeOS', style: AppTypography.title(color: textPrimary)),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            _SectionLabel('INSIGHTS', textSecondary),
            _DrawerItem(
              icon: Icons.insights_rounded,
              title: 'Life Analytics',
              onTap: () => _open(context, const AnalyticsScreen()),
            ),
            _DrawerItem(
              icon: Icons.military_tech_outlined,
              title: 'Life Score & XP',
              onTap: () => _open(context, const GamificationScreen()),
            ),
            _DrawerItem(
              icon: Icons.pie_chart_outline_rounded,
              title: 'Wheel of Life',
              onTap: () => _open(context, const WheelOfLifeScreen()),
            ),

            const SizedBox(height: AppSpacing.md),
            _SectionLabel('DAILY & PRODUCTIVITY', textSecondary),
            _DrawerItem(
              icon: Icons.check_circle_outline_rounded,
              title: 'Tasks',
              onTap: () => _open(context, const TasksScreen()),
            ),
            _DrawerItem(
              icon: Icons.repeat_rounded,
              title: 'Habits & Analysis',
              onTap: () => _open(context, const HabitsScreen()),
            ),
            _DrawerItem(
              icon: Icons.schedule_rounded,
              title: '24-Hour Routine',
              onTap: () => _open(context, const RoutineScreen()),
            ),
            _DrawerItem(
              icon: Icons.timer_outlined,
              title: 'Focus & Pomodoro',
              onTap: () {
                Navigator.pop(context);
                FocusScreen.open(context);
              },
            ),
            _DrawerItem(
              icon: Icons.grid_view_rounded,
              title: 'Eisenhower Matrix',
              onTap: () => _open(context, const EisenhowerMatrixScreen()),
            ),

            const SizedBox(height: AppSpacing.md),
            _SectionLabel('PLAN & KNOWLEDGE', textSecondary),
            _DrawerItem(
              icon: Icons.flag_outlined,
              title: 'Goals & Milestones',
              onTap: () => _open(context, const GoalsScreen()),
            ),
            _DrawerItem(
              icon: Icons.layers_outlined,
              title: 'Projects',
              onTap: () => _open(context, const ProjectsScreen()),
            ),
            _DrawerItem(
              icon: Icons.route_rounded,
              title: 'Learning Roadmaps',
              onTap: () => _open(context, const RoadmapsScreen()),
            ),
            _DrawerItem(
              icon: Icons.note_outlined,
              title: 'Notes',
              onTap: () => _open(context, const NotesScreen()),
            ),
            _DrawerItem(
              icon: Icons.auto_stories_outlined,
              title: 'Journal & Reflection',
              onTap: () => _open(context, const JournalScreen()),
            ),

            const SizedBox(height: AppSpacing.md),
            _SectionLabel('SYSTEM', textSecondary),
            _DrawerItem(
              icon: Icons.settings_outlined,
              title: 'Settings & Theme',
              onTap: () => _open(context, const SettingsScreen()),
            ),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final Color color;
  const _SectionLabel(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.xs, AppSpacing.xs, AppSpacing.xs),
      child: Text(
        text,
        style: AppTypography.caption(color: color).copyWith(letterSpacing: 0.9),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.inner)),
      leading: Icon(icon, size: 20, color: textSecondary),
      title: Text(title, style: AppTypography.body(color: textPrimary)),
      onTap: onTap,
    );
  }
}
