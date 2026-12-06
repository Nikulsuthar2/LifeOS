import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/knowledge_hub.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cosmic_widgets.dart';

class HubItemCard extends StatelessWidget {
  final HubItem item;
  final Widget? trailing;
  final Widget? bottomActions;
  final VoidCallback? onTap;
  final bool showTopicBadge;

  const HubItemCard({
    super.key,
    required this.item,
    this.trailing,
    this.bottomActions,
    this.onTap,
    this.showTopicBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return CosmicCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    item.imageUrl!,
                    width: 44,
                    height: 58,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 44,
                      height: 58,
                      decoration: BoxDecoration(
                        color: item.mediaType.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(item.resolvedIcon, size: 20, color: item.mediaType.color),
                    ),
                  ),
                )
              else
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: item.mediaType.color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(item.resolvedIcon, size: 19, color: item.mediaType.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          decoration: item.isCompleted ? TextDecoration.lineThrough : null,
                          color: item.isCompleted
                              ? (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted)
                              : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _buildBadge(
                            label: item.mediaType.label,
                            color: item.mediaType.color,
                            isDark: isDark,
                          ),
                          if (showTopicBadge && item.topicCategory != null && item.topicCategory!.isNotEmpty)
                            _buildBadge(
                              label: item.topicCategory!,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                              isDark: isDark,
                              neutral: true,
                            ),
                          if (item.progress.isNotEmpty)
                            _buildBadge(
                              label: item.progress,
                              color: AppColors.success,
                              isDark: isDark,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            if (item.takeawayNote.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                item.takeawayNote,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                ),
              ),
            ],
            if (item.youtubeThumbnailUrl != null) ...[
              const SizedBox(height: 10),
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: item.url!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('YouTube URL copied to clipboard'), duration: Duration(seconds: 1)),
                  );
                },
                borderRadius: BorderRadius.circular(12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Image.network(
                          item.youtubeThumbnailUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated,
                            child: const Icon(Icons.play_circle_outline, size: 36),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
                      ),
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'YouTube Video · Tap to copy link',
                            style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ] else if (item.url != null && item.url!.isNotEmpty) ...[
              const SizedBox(height: 10),
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: item.url!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('URL copied to clipboard'), duration: Duration(seconds: 1)),
                  );
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCardElevated : const Color(0xFFF4F4F6),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.public_rounded, size: 16, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Uri.tryParse(item.url!)?.host.replaceFirst('www.', '') ?? 'Web Page',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                              ),
                            ),
                            Text(
                              item.url!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.copy_rounded,
                        size: 14,
                        color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (item.tags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: item.tags
                    .map(
                      (tag) => Text(
                        '#$tag',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            if (bottomActions != null) ...[
              const SizedBox(height: 10),
              bottomActions!,
            ],
          ],
        ),
    );
  }

  Widget _buildBadge({
    required String label,
    required Color color,
    required bool isDark,
    bool neutral = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: neutral
            ? (isDark ? const Color(0xFF222227) : const Color(0xFFF4F4F6))
            : color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
