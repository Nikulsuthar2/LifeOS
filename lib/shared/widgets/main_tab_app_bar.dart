import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../features/settings/screens/settings_screen.dart';

/// Unified, fixed top AppBar shared across all 4 main tabs (Today, Plan, Hub, Health).
/// Provides identical height, padding, title sizing, drawer trigger, optional tab actions,
/// a trailing Settings icon button, and a 1px bottom border matching the bottom nav bar.
class MainTabAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final bool showSettings;
  final Key? settingsButtonKey;
  final PreferredSizeWidget? bottom;
  final bool showBottomBorder;

  const MainTabAppBar({
    super.key,
    required this.title,
    this.titleWidget,
    this.actions,
    this.showSettings = true,
    this.settingsButtonKey,
    this.bottom,
    this.showBottomBorder = true,
  });

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0) + (showBottomBorder ? 1 : 0),
      );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return AppBar(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 4,
      leading: Builder(
        builder: (ctx) => IconButton(
          tooltip: 'Modules',
          icon: Icon(Icons.menu_rounded, color: textSecondary),
          onPressed: () => Scaffold.of(ctx).openDrawer(),
        ),
      ),
      title: titleWidget ?? Text(title, style: AppTypography.title(color: textPrimary)),
      actions: [
        ...?actions,
        if (showSettings) ...[
          IconButton(
            key: settingsButtonKey,
            tooltip: 'Settings',
            icon: Icon(Icons.settings_outlined, color: textSecondary),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ],
      bottom: bottom != null || showBottomBorder
          ? PreferredSize(
              preferredSize: Size.fromHeight(
                (bottom?.preferredSize.height ?? 0) + (showBottomBorder ? 1 : 0),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ?bottom,
                  if (showBottomBorder) Container(height: 1, color: border),
                ],
              ),
            )
          : null,
    );
  }
}
