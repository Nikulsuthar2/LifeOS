import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// shadcn / iOS-style flat surface card with a 1px hairline border, 16px radius, and 16px padding.
/// Adapts cleanly to both Light and Dark themes.
class AppCard extends StatelessWidget {
  final Widget child;
  final Widget? header;
  final EdgeInsetsGeometry? padding;
  final Color? accentEdgeColor;
  final bool raised;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const AppCard({
    super.key,
    required this.child,
    this.header,
    this.padding,
    this.accentEdgeColor,
    this.raised = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = raised
        ? (isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated)
        : (isDark ? AppColors.darkSurface : AppColors.lightSurface);
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final content = Padding(
      padding: padding ?? const EdgeInsets.all(AppSpacing.cardPadding),
      child: header == null
          ? child
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                header!,
                const SizedBox(height: AppSpacing.md),
                child,
              ],
            ),
    );

    final inner = accentEdgeColor == null
        ? content
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 3, color: accentEdgeColor),
                Expanded(child: content),
              ],
            ),
          );

    return Material(
      color: surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: border, width: 1),
      ),
      child: (onTap != null || onLongPress != null)
          ? InkWell(
              onTap: onTap,
              onLongPress: onLongPress,
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
                child: inner,
              ),
            )
          : inner,
    );
  }
}

/// Section header with title, optional trailing action, and a 12px gap below.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final titleColor = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sectionGap),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTypography.title(color: titleColor),
            ),
          ),
          if (actionLabel != null && onActionTap != null)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
              child: TextButton(
                onPressed: onActionTap,
                style: TextButton.styleFrom(
                  foregroundColor: primary,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                ),
                child: Text(
                  actionLabel!,
                  style: AppTypography.caption(color: primary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Minimal circular progress ring in two standard sizes: header (44px) and card (56px).
class ProgressRing extends StatelessWidget {
  final int completed;
  final int total;
  final double size;
  final double strokeWidth;

  const ProgressRing._({
    super.key,
    required this.completed,
    required this.total,
    required this.size,
    required this.strokeWidth,
  });

  factory ProgressRing.header({
    Key? key,
    required int completed,
    required int total,
  }) =>
      ProgressRing._(
        key: key,
        completed: completed,
        total: total,
        size: 44,
        strokeWidth: 4,
      );

  factory ProgressRing.card({
    Key? key,
    required int completed,
    required int total,
  }) =>
      ProgressRing._(
        key: key,
        completed: completed,
        total: total,
        size: 56,
        strokeWidth: 5,
      );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final trackColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    final targetRatio = total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: targetRatio),
            duration: reduceMotion ? Duration.zero : AppDurations.normal,
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: strokeWidth,
                  backgroundColor: trackColor,
                  valueColor: AlwaysStoppedAnimation<Color>(primary),
                ),
              );
            },
          ),
          Text(
            '$completed/$total',
            style: AppTypography.tabular(
              AppTypography.caption(color: textColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fixed-height (36px) pill filter chip that never truncates text mid-word.
class AppFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Material(
      color: selected ? primary.withValues(alpha: 0.14) : surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(
          color: selected ? primary : border,
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          height: AppSpacing.chipHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          alignment: Alignment.center,
          child: Text(
            label,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: AppTypography.caption(
              color: selected ? primary : textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Scrollable filter chip row with a subtle fade edge on the right.
class AppFilterChipRow extends StatelessWidget {
  final List<Widget> children;

  const AppFilterChipRow({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Colors.white, Colors.white, Colors.transparent],
        stops: [0.0, 0.92, 1.0],
      ).createShader(bounds),
      blendMode: BlendMode.dstIn,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(right: AppSpacing.xl),
        child: Row(
          children: [
            for (int i = 0; i < children.length; i++) ...[
              children[i],
              if (i < children.length - 1) const SizedBox(width: AppSpacing.sm),
            ],
          ],
        ),
      ),
    );
  }
}

/// Time-aligned row: time range on the left (caption + tabular), title & 4px category dot in middle,
/// and a single trailing meta/action widget on the right.
class TimeBlockRow extends StatelessWidget {
  final String timeLabel;
  final String? endTimeLabel;
  final String title;
  final AppCategory category;
  final bool isCompleted;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const TimeBlockRow({
    super.key,
    required this.timeLabel,
    this.endTimeLabel,
    required this.title,
    required this.category,
    this.isCompleted = false,
    this.trailing,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textMuted = isDark ? AppColors.darkTextTertiary : AppColors.lightTextMuted;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(AppRadius.inner),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.xs),
          child: Row(
            children: [
              SizedBox(
                width: 68,
                child: endTimeLabel == null
                    ? Text(
                        timeLabel,
                        style: AppTypography.tabular(
                          AppTypography.caption(
                            color: isCompleted ? textMuted : textSecondary,
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            timeLabel,
                            style: AppTypography.tabular(
                              AppTypography.caption(
                                color: isCompleted ? textMuted : textSecondary,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 18, top: 2, bottom: 2),
                            child: Container(
                              width: 1,
                              height: 8,
                              color: border,
                            ),
                          ),
                          Text(
                            endTimeLabel!,
                            style: AppTypography.tabular(
                              AppTypography.caption(
                                color: textMuted,
                              ).copyWith(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
              ),
              Container(
                width: AppSpacing.categoryDotSize,
                height: AppSpacing.categoryDotSize,
                decoration: BoxDecoration(
                  color: isCompleted ? textMuted : category.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body(
                    color: isCompleted ? textMuted : textPrimary,
                  ).copyWith(
                    decoration: isCompleted ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.sm),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Concise empty state: icon, one line of message, and one optional action button.
class AppEmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final iconColor = isDark ? AppColors.darkTextTertiary : AppColors.lightTextMuted;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl, vertical: AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 28, color: iconColor),
            const SizedBox(height: AppSpacing.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.body(color: textSecondary),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
                child: FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
