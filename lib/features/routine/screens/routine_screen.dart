import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/routine.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/time_utils.dart';
import '../../../core/widgets/design_system.dart';
import '../../settings/screens/settings_screen.dart';
import '../providers/routine_provider.dart';
import '../repositories/routine_repository.dart';

class RoutineScreen extends ConsumerStatefulWidget {
  const RoutineScreen({super.key});

  @override
  ConsumerState<RoutineScreen> createState() => _RoutineScreenState();
}

class _RoutineScreenState extends ConsumerState<RoutineScreen> with SingleTickerProviderStateMixin {
  final _uuid = const Uuid();
  late final TabController _tabController;

  late final List<(int, String)> _dayTabs = [
    (0, 'All'),
    (DateTime.now().weekday, 'Today'),
    (1, 'Mon'),
    (2, 'Tue'),
    (3, 'Wed'),
    (4, 'Thu'),
    (5, 'Fri'),
    (6, 'Sat'),
    (7, 'Sun'),
  ];

  @override
  void initState() {
    super.initState();
    final currentDay = ref.read(selectedRoutineWeekdayProvider);
    final initialIdx = _dayTabs.indexWhere((t) => t.$1 == currentDay);
    _tabController = TabController(
      length: _dayTabs.length,
      vsync: this,
      initialIndex: initialIdx >= 0 ? initialIdx : 0,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;

    final routineAsync = ref.watch(filteredRoutineBlocksProvider);
    final activeBlock = ref.watch(currentActiveBlockProvider);
    final timeStr = DateFormat('h:mm a').format(DateTime.now());

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 4,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: textPrimary),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: Text('24-Hour Routine', style: AppTypography.title(color: textPrimary)),
        actions: [
          IconButton(
            tooltip: 'Add Time Block',
            icon: Icon(Icons.add_rounded, size: 22, color: textPrimary),
            onPressed: () => _showAddEditBlockSheet(),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: Icon(Icons.settings_outlined, size: 21, color: textSecondary),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Active Now Card (above TabBar)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
              AppSpacing.screenHorizontal,
              AppSpacing.sm,
            ),
            child: AppCard(
              accentEdgeColor: activeBlock?.color ?? primary,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        activeBlock != null ? 'ACTIVE NOW · $timeStr' : 'FREE TIME · $timeStr',
                        style: AppTypography.caption(color: activeBlock?.color ?? primary).copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const Spacer(),
                      if (activeBlock != null)
                        Text(
                          activeBlock.formattedDuration,
                          style: AppTypography.tabular(
                            AppTypography.caption(color: activeBlock.color)
                                .copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    activeBlock?.title ?? 'No scheduled block right now',
                    style: AppTypography.title(color: textPrimary),
                  ),
                  if (activeBlock != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${TimeUtils.formatTo12Hour(activeBlock.startTime)} – ${TimeUtils.formatTo12Hour(activeBlock.endTime)} · ${activeBlock.category}',
                      style: AppTypography.caption(color: textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // 2. Native TabBar (All first, then Today, Mon..Sun) + 1px bottom border
          TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            dividerColor: Colors.transparent,
            indicatorColor: primary,
            indicatorWeight: 2,
            labelColor: textPrimary,
            unselectedLabelColor: textSecondary,
            labelStyle: AppTypography.caption(color: textPrimary)
                .copyWith(fontWeight: FontWeight.w600),
            unselectedLabelStyle: AppTypography.caption(color: textSecondary),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            onTap: (index) {
              ref.read(selectedRoutineWeekdayProvider.notifier).state = _dayTabs[index].$1;
            },
            tabs: _dayTabs.map((t) => Tab(height: 42, text: t.$2)).toList(),
          ),
          Container(height: 1, color: border),

          // 3. Full-width Flat Routine Blocks (no card, no border radius)
          Expanded(
            child: routineAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
              error: (e, _) => Center(child: Text('Error loading routine: $e')),
              data: (blocks) {
                if (blocks.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenHorizontal),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: AppCard(
                        child: AppEmptyState(
                          icon: Icons.schedule_rounded,
                          message: 'No blocks for this day. Customize your 24-hour routine.',
                          actionLabel: 'Add Time Block',
                          onAction: () => _showAddEditBlockSheet(),
                        ),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 104, left: 20),
                  itemCount: blocks.length,
                  separatorBuilder: (_, _) => Divider(height: 1, thickness: 1, color: border),
                  itemBuilder: (context, index) {
                    final block = blocks[index];
                    final isNow = block.isNow();

                    return InkWell(
                      onTap: () => _showAddEditBlockSheet(block: block),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: isNow ? block.color.withValues(alpha: 0.06) : surface,
                          border: Border(
                            top: index == 0 ? BorderSide(color: border) : BorderSide.none,
                            bottom: index == blocks.length - 1
                                ? BorderSide(color: border)
                                : BorderSide.none,
                            left: BorderSide(color: block.color, width: 3.5),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screenHorizontal,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 72,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    TimeUtils.formatTo12Hour(block.startTime),
                                    style: AppTypography.tabular(
                                      AppTypography.caption(color: textPrimary)
                                          .copyWith(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    TimeUtils.formatTo12Hour(block.endTime),
                                    style: AppTypography.tabular(
                                      AppTypography.caption(color: textMuted)
                                          .copyWith(fontSize: 11),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          block.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.body(color: textPrimary)
                                              .copyWith(fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      if (isNow)
                                        Container(
                                          margin: const EdgeInsets.only(left: 6),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: block.color.withValues(alpha: 0.16),
                                            borderRadius: BorderRadius.circular(AppRadius.pill),
                                          ),
                                          child: Text(
                                            'NOW',
                                            style: TextStyle(
                                              color: block.color,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${block.category} · ${block.formattedDuration} · ${block.daysSummaryLabel}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.caption(color: textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, size: 18, color: textMuted),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAddEditBlockSheet({RoutineBlock? block}) {
    final titleCtrl = TextEditingController(text: block?.title ?? '');
    final notesCtrl = TextEditingController(text: block?.notes ?? '');
    String startTime = block?.startTime ?? '08:00';
    String endTime = block?.endTime ?? '09:30';
    String category = block?.category ?? 'Deep Work';
    int colorValue = block?.colorValue ?? 0xFF6366F1;

    Set<int> selectedDays;
    final rawDays = block?.daysOfWeek ?? 'all';
    if (rawDays == 'all' || rawDays.isEmpty) {
      selectedDays = {1, 2, 3, 4, 5, 6, 7};
    } else {
      selectedDays = rawDays
          .split(',')
          .map((e) => int.tryParse(e.trim()))
          .whereType<int>()
          .toSet();
      if (selectedDays.isEmpty) selectedDays = {1, 2, 3, 4, 5, 6, 7};
    }

    final categories = ['Morning', 'Deep Work', 'Health', 'Learning', 'Evening', 'Sleep', 'Rest', 'Meals'];
    final colors = [
      0xFF6366F1,
      0xFF10B981,
      0xFFF59E0B,
      0xFFEC4899,
      0xFF8B5CF6,
      0xFF06B6D4,
      0xFFE07A7A,
      0xFF64748B,
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final primary = Theme.of(ctx).colorScheme.primary;
          final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
              ? const Color(0xFF141416)
              : Colors.white;

          String encodeDays() {
            if (selectedDays.length == 7) return 'all';
            final sorted = selectedDays.toList()..sort();
            return sorted.join(',');
          }

          return Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        block == null ? 'Add Time Block' : 'Edit Time Block',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      if (block != null)
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.softDanger),
                          onPressed: () async {
                            await ref.read(routineRepositoryProvider).deleteRoutineBlock(block.id);
                            ref.invalidate(routineBlocksProvider);
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: titleCtrl,
                    autofocus: block == null,
                    decoration: const InputDecoration(
                      labelText: 'Block Title',
                      hintText: 'e.g. Deep Study, Morning Workout',
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 12-Hour Time Pickers with proper dark/light contrast
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: Icon(Icons.access_time_rounded, size: 16, color: primary),
                          label: Text(
                            'Start: ${TimeUtils.formatTo12Hour(startTime)}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: BorderSide(
                              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                            ),
                          ),
                          onPressed: () async {
                            final parts = startTime.split(':').map(int.parse).toList();
                            final t = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay(hour: parts[0], minute: parts[1]),
                            );
                            if (t != null) {
                              setSheetState(() {
                                startTime = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: Icon(Icons.access_time_filled_rounded, size: 16, color: primary),
                          label: Text(
                            'End: ${TimeUtils.formatTo12Hour(endTime)}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: BorderSide(
                              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                            ),
                          ),
                          onPressed: () async {
                            final parts = endTime.split(':').map(int.parse).toList();
                            final t = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay(hour: parts[0], minute: parts[1]),
                            );
                            if (t != null) {
                              setSheetState(() {
                                endTime = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Category Dropdown (instead of extra chips)
                  DropdownButtonFormField<String>(
                    initialValue: categories.contains(category) ? category : categories.first,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: categories
                        .map((cat) => DropdownMenuItem(value: cat, child: Text(cat)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setSheetState(() => category = val);
                    },
                  ),
                  const SizedBox(height: 14),

                  // Schedule Days Presets + Individual Day Pills
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Repeat Days', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Row(
                        children: [
                          TextButton(
                            onPressed: () => setSheetState(() => selectedDays = {1, 2, 3, 4, 5, 6, 7}),
                            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                            child: const Text('Every day', style: TextStyle(fontSize: 11)),
                          ),
                          TextButton(
                            onPressed: () => setSheetState(() => selectedDays = {1, 2, 3, 4, 5}),
                            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                            child: const Text('Workdays', style: TextStyle(fontSize: 11)),
                          ),
                          TextButton(
                            onPressed: () => setSheetState(() => selectedDays = {6, 7}),
                            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                            child: const Text('Weekend', style: TextStyle(fontSize: 11)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final entry in const {
                        1: 'M',
                        2: 'T',
                        3: 'W',
                        4: 'T',
                        5: 'F',
                        6: 'S',
                        7: 'S',
                      }.entries)
                        GestureDetector(
                          onTap: () {
                            setSheetState(() {
                              if (selectedDays.contains(entry.key)) {
                                if (selectedDays.length > 1) selectedDays.remove(entry.key);
                              } else {
                                selectedDays.add(entry.key);
                              }
                            });
                          },
                          child: Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selectedDays.contains(entry.key)
                                  ? primary
                                  : (isDark ? AppColors.darkCardElevated : const Color(0xFFF2F2F7)),
                              border: Border.all(
                                color: selectedDays.contains(entry.key)
                                    ? primary
                                    : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                              ),
                            ),
                            child: Text(
                              entry.value,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: selectedDays.contains(entry.key)
                                    ? onPrimary
                                    : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Accent Color
                  const Text('Accent Color', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Row(
                    children: colors.map((col) {
                      final isSel = colorValue == col;
                      return GestureDetector(
                        onTap: () => setSheetState(() => colorValue = col),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Color(col),
                            shape: BoxShape.circle,
                            border: isSel
                                ? Border.all(
                                    color: isDark ? Colors.white : Colors.black,
                                    width: 2.5,
                                  )
                                : null,
                          ),
                          child: isSel ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Notes (Optional)',
                      hintText: 'Add routine details...',
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: onPrimary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () async {
                        final title = titleCtrl.text.trim();
                        if (title.isEmpty) return;

                        final newBlock = RoutineBlock(
                          id: block?.id ?? _uuid.v4(),
                          title: title,
                          startTime: startTime,
                          endTime: endTime,
                          category: category,
                          colorValue: colorValue,
                          daysOfWeek: encodeDays(),
                          notes: notesCtrl.text.trim(),
                        );

                        await ref.read(routineRepositoryProvider).saveRoutineBlock(newBlock);
                        ref.invalidate(routineBlocksProvider);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Text(
                        block == null ? 'Save Block' : 'Update Block',
                        style: TextStyle(fontWeight: FontWeight.w700, color: onPrimary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
