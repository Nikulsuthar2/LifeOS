import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/design_system.dart';
import '../../settings/screens/settings_screen.dart';
import '../models/wheel_of_life.dart';
import '../providers/wheel_of_life_provider.dart';
import '../widgets/wheel_of_life_chart.dart';

class WheelOfLifeScreen extends ConsumerStatefulWidget {
  const WheelOfLifeScreen({super.key});

  @override
  ConsumerState<WheelOfLifeScreen> createState() => _WheelOfLifeScreenState();
}

class _WheelOfLifeScreenState extends ConsumerState<WheelOfLifeScreen> {
  late Map<WheelArea, int> _draftScores;
  final _noteController = TextEditingController();
  WheelArea? _selectedArea;
  WheelSnapshot? _compareSnapshot;
  WheelChartStyle _chartStyle = WheelChartStyle.polar;
  bool _initializedFromLatest = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _draftScores = {for (final a in WheelArea.values) a: 5};
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _showRateAreaSheet(WheelArea area) {
    int tempScore = _draftScores[area] ?? 5;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
          final elevated = isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;
          final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
          final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
          final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

          return SafeArea(
            top: false,
            child: Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
                border: Border(top: BorderSide(color: border)),
              ),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: border,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: area.color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${area.pillar.label} · ${area.label}',
                          style: AppTypography.title(color: textPrimary),
                        ),
                      ),
                      Text(
                        '$tempScore / 10',
                        style: AppTypography.tabular(
                          AppTypography.title(color: area.color),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: List.generate(11, (val) {
                      final isSel = tempScore == val;
                      return InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setSheetState(() => tempScore = val);
                          setState(() {
                            _selectedArea = area;
                            _draftScores[area] = val;
                          });
                        },
                        borderRadius: BorderRadius.circular(AppRadius.inner),
                        child: Container(
                          width: 44,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSel ? area.color.withValues(alpha: 0.18) : elevated,
                            borderRadius: BorderRadius.circular(AppRadius.inner),
                            border: Border.all(color: isSel ? area.color : border),
                          ),
                          child: Text(
                            '$val',
                            style: AppTypography.tabular(
                              AppTypography.body(color: isSel ? area.color : textSecondary)
                                  .copyWith(fontWeight: isSel ? FontWeight.w700 : FontWeight.w500),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    height: 46,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(sheetCtx),
                      child: const Text('Done'),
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

  Future<void> _saveCheckIn() async {
    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final dateStr = DateFormat('yyyy-MM-dd').format(now);
      final snapshot = WheelSnapshot(
        id: const Uuid().v4(),
        dateStr: dateStr,
        scores: Map<WheelArea, int>.from(_draftScores),
        note: _noteController.text.trim(),
        createdAt: now,
      );
      await ref.read(wheelOfLifeRepositoryProvider).saveSnapshot(snapshot);
      ref.invalidate(wheelSnapshotsProvider);
      ref.invalidate(latestWheelSnapshotProvider);
      HapticFeedback.mediumImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Wheel of Life check-in saved to history!')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteSnapshot(WheelSnapshot snap) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Check-in?'),
        content: Text('Remove the ${snap.dateStr} Wheel of Life snapshot?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.urgent,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (_compareSnapshot?.id == snap.id) {
        setState(() => _compareSnapshot = null);
      }
      await ref.read(wheelOfLifeRepositoryProvider).deleteSnapshot(snap.id);
      ref.invalidate(wheelSnapshotsProvider);
      ref.invalidate(latestWheelSnapshotProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final elevated = isDark ? AppColors.darkCardElevated : AppColors.lightCardElevated;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final primary = Theme.of(context).colorScheme.primary;

    final snapshotsAsync = ref.watch(wheelSnapshotsProvider);
    final snapshots = snapshotsAsync.value ?? const <WheelSnapshot>[];

    if (!_initializedFromLatest && snapshots.isNotEmpty) {
      _initializedFromLatest = true;
      _draftScores = Map<WheelArea, int>.from(snapshots.first.scores);
      if (snapshots.length > 1) {
        _compareSnapshot = snapshots[1];
      }
    }

    final draftSnapshot = WheelSnapshot(
      id: 'draft',
      dateStr: DateFormat('yyyy-MM-dd').format(DateTime.now()),
      scores: _draftScores,
      note: _noteController.text.trim(),
      createdAt: DateTime.now(),
    );

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 4,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Wheel of Life', style: AppTypography.title(color: textPrimary)),
        actions: [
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: border),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.lg,
          AppSpacing.screenHorizontal,
          48,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Interactive Wheel Card
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Current Balance',
                            style: AppTypography.title(color: textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tap any slice or adjust sliders below',
                            style: AppTypography.caption(color: textSecondary),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: elevated,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: border),
                        ),
                        child: Text(
                          '${draftSnapshot.averageScore.toStringAsFixed(1)} / 10',
                          style: AppTypography.tabular(
                            AppTypography.caption(color: textPrimary)
                                .copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<WheelChartStyle>(
                      showSelectedIcon: false,
                      segments: WheelChartStyle.values
                          .map((s) => ButtonSegment(value: s, label: Text(s.label)))
                          .toList(),
                      selected: {_chartStyle},
                      onSelectionChanged: (val) {
                        if (val.isNotEmpty) setState(() => _chartStyle = val.first);
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Center(
                    child: WheelOfLifeChart(
                      snapshot: draftSnapshot,
                      compareSnapshot: _compareSnapshot,
                      selectedArea: _selectedArea,
                      style: _chartStyle,
                      size: 316,
                      onAreaTap: (area) => setState(() => _selectedArea = area),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: WheelPillar.values.map((p) {
                      final avg = draftSnapshot.averageForPillar(p);
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(color: p.color, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${p.label} ${avg.toStringAsFixed(1)}',
                            style: AppTypography.tabular(
                              AppTypography.caption(color: textSecondary)
                                  .copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                  if (_compareSnapshot != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Outline comparing against ${_compareSnapshot!.dateStr}',
                      style: AppTypography.caption(color: textMuted).copyWith(fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // 2. Pillar Cards (scroll-safe: +/- steppers + tap to pick 0..10 in sheet)
            for (final pillar in WheelPillar.values) ...[
              SectionHeader(title: pillar.label),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (int i = 0; i < 3; i++) ...[
                      Builder(
                        builder: (context) {
                          final areas =
                              WheelArea.values.where((a) => a.pillar == pillar).toList();
                          final area = areas[i];
                          final score = _draftScores[area] ?? 5;
                          final isSelected = _selectedArea == area;
                          final delta = _compareSnapshot != null
                              ? score - _compareSnapshot!.scoreFor(area)
                              : null;

                          return InkWell(
                            onTap: () => _showRateAreaSheet(area),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: area.color,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          area.label,
                                          style: AppTypography.body(color: textPrimary).copyWith(
                                            fontWeight:
                                                isSelected ? FontWeight.w700 : FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      if (delta != null && delta != 0)
                                        Padding(
                                          padding: const EdgeInsets.only(right: 8),
                                          child: Text(
                                            delta > 0 ? '+$delta' : '$delta',
                                            style: AppTypography.tabular(
                                              AppTypography.caption(
                                                color: delta > 0
                                                    ? AppColors.success
                                                    : AppColors.urgent,
                                              ).copyWith(fontWeight: FontWeight.w700),
                                            ),
                                          ),
                                        ),
                                      _ScoreStepButton(
                                        icon: Icons.remove_rounded,
                                        enabled: score > 0,
                                        border: border,
                                        elevated: elevated,
                                        iconColor: textPrimary,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          setState(() {
                                            _selectedArea = area;
                                            _draftScores[area] = (score - 1).clamp(0, 10);
                                          });
                                        },
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 10),
                                        child: Text(
                                          '$score/10',
                                          style: AppTypography.tabular(
                                            AppTypography.caption(color: area.color)
                                                .copyWith(fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                      ),
                                      _ScoreStepButton(
                                        icon: Icons.add_rounded,
                                        enabled: score < 10,
                                        border: border,
                                        elevated: elevated,
                                        iconColor: textPrimary,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          setState(() {
                                            _selectedArea = area;
                                            _draftScores[area] = (score + 1).clamp(0, 10);
                                          });
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(AppRadius.pill),
                                    child: LinearProgressIndicator(
                                      value: score / 10.0,
                                      minHeight: 5,
                                      backgroundColor: border,
                                      valueColor: AlwaysStoppedAnimation<Color>(area.color),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      if (i < 2) Divider(height: 1, thickness: 1, color: border),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // 3. Reflection Note + Save Check-in Button
            Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: border),
              ),
              child: TextField(
                controller: _noteController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Reflection note for this check-in (optional)...',
                  hintStyle: TextStyle(color: textMuted, fontSize: 13.5),
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: _isSaving ? null : _saveCheckIn,
                icon: const Icon(Icons.bookmark_added_outlined, size: 18),
                label: Text(_isSaving ? 'Saving...' : 'Save Check-in'),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // 4. Snapshot History
            const SectionHeader(title: 'Check-in History'),
            if (snapshots.isEmpty)
              AppCard(
                child: AppEmptyState(
                  icon: Icons.pie_chart_outline_rounded,
                  message: 'No saved check-ins yet. Rate your 9 areas above and tap Save Check-in.',
                  actionLabel: 'Save First Check-in',
                  onAction: _saveCheckIn,
                ),
              )
            else
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (int i = 0; i < snapshots.length; i++) ...[
                      Builder(
                        builder: (context) {
                          final snap = snapshots[i];
                          final isComparing = _compareSnapshot?.id == snap.id;
                          return InkWell(
                            onTap: () {
                              setState(() {
                                _draftScores = Map<WheelArea, int>.from(snap.scores);
                                _noteController.text = snap.note;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              snap.dateStr,
                                              style: AppTypography.body(color: textPrimary)
                                                  .copyWith(fontWeight: FontWeight.w600),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: elevated,
                                                borderRadius: BorderRadius.circular(AppRadius.pill),
                                                border: Border.all(color: border),
                                              ),
                                              child: Text(
                                                '${snap.averageScore.toStringAsFixed(1)}/10',
                                                style: AppTypography.tabular(
                                                  AppTypography.caption(color: textPrimary)
                                                      .copyWith(fontWeight: FontWeight.w600),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Work ${snap.averageForPillar(WheelPillar.work).toStringAsFixed(1)} · '
                                          'Health ${snap.averageForPillar(WheelPillar.health).toStringAsFixed(1)} · '
                                          'Rel ${snap.averageForPillar(WheelPillar.relationship).toStringAsFixed(1)}',
                                          style: AppTypography.caption(color: textSecondary),
                                        ),
                                        if (snap.note.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            snap.note,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.caption(color: textMuted),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: isComparing ? 'Stop comparing' : 'Compare on wheel',
                                    icon: Icon(
                                      isComparing
                                          ? Icons.compare_arrows_rounded
                                          : Icons.compare_outlined,
                                      size: 19,
                                      color: isComparing ? primary : textMuted,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _compareSnapshot = isComparing ? null : snap;
                                      });
                                    },
                                  ),
                                  IconButton(
                                    tooltip: 'Delete check-in',
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: textMuted,
                                    ),
                                    onPressed: () => _deleteSnapshot(snap),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      if (i < snapshots.length - 1)
                        Divider(height: 1, thickness: 1, color: border),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScoreStepButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final Color border;
  final Color elevated;
  final Color iconColor;
  final VoidCallback onTap;

  const _ScoreStepButton({
    required this.icon,
    required this.enabled,
    required this.border,
    required this.elevated,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: elevated,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: border),
        ),
        child: Icon(
          icon,
          size: 16,
          color: enabled ? iconColor : iconColor.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}
