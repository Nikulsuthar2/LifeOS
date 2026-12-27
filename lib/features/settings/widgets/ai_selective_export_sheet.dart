import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';

enum AiExportScope { today, last7Days, allTime }

/// Bottom sheet allowing the user to selectively export specific LifeOS modules
/// and date ranges to clipboard as clean JSON for AI analysis.
class AiSelectiveExportSheet extends StatefulWidget {
  const AiSelectiveExportSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AiSelectiveExportSheet(),
    );
  }

  @override
  State<AiSelectiveExportSheet> createState() => _AiSelectiveExportSheetState();
}

class _AiSelectiveExportSheetState extends State<AiSelectiveExportSheet> {
  AiExportScope _scope = AiExportScope.today;
  bool _includeTasks = true;
  bool _includeHabits = true;
  bool _includeRoutine = false;
  bool _includeFocus = true;
  bool _includeHealth = true;
  bool _includeGoals = false;
  bool _includeProjects = false;
  bool _includeRoadmaps = false;
  bool _includeHubNotes = false;
  bool _includeWheelOfLife = false;
  bool _isExporting = false;

  bool _matchesDate(dynamic rawValue, DateTime cutoff, String todayStr) {
    if (_scope == AiExportScope.allTime) return true;
    if (rawValue == null) return false;
    final str = rawValue.toString();
    if (str.isEmpty) return false;
    if (_scope == AiExportScope.today) {
      return str.startsWith(todayStr);
    }
    final parsed = DateTime.tryParse(str);
    if (parsed == null) return false;
    return !parsed.isBefore(cutoff);
  }

  Future<void> _copyExport() async {
    setState(() => _isExporting = true);
    try {
      final db = await AppDatabase.instance.database;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final todayStr = DateFormat('yyyy-MM-dd').format(today);
      final cutoff = _scope == AiExportScope.today
          ? today
          : today.subtract(const Duration(days: 6));

      final payload = <String, dynamic>{
        'exported_at': now.toIso8601String(),
        'scope': _scope.name,
        'date': todayStr,
      };

      if (_includeTasks) {
        final rows = await db.query('tasks');
        payload['tasks'] = rows.where((r) {
          if (_scope == AiExportScope.allTime) return true;
          return _matchesDate(r['due_date'], cutoff, todayStr) ||
              _matchesDate(r['completed_at'], cutoff, todayStr);
        }).toList();
      }

      if (_includeHabits) {
        final habits = await db.query('habits');
        final logs = await db.query('habit_logs');
        payload['habits'] = habits;
        payload['habit_logs'] = logs.where((r) {
          return _matchesDate(r['date_str'], cutoff, todayStr);
        }).toList();
      }

      if (_includeRoutine) {
        payload['routine_blocks'] = await db.query('routines_24h');
      }

      if (_includeFocus) {
        final sessions = await db.query('focus_sessions');
        payload['focus_sessions'] = sessions.where((r) {
          return _matchesDate(r['started_at'], cutoff, todayStr);
        }).toList();
      }

      if (_includeHealth) {
        final logs = await db.query('health_logs');
        final meals = await db.query('meal_logs');
        final workouts = await db.query('workout_logs');
        payload['health_logs'] =
            logs.where((r) => _matchesDate(r['logged_at'], cutoff, todayStr)).toList();
        payload['meal_logs'] =
            meals.where((r) => _matchesDate(r['logged_at'], cutoff, todayStr)).toList();
        payload['workout_logs'] =
            workouts.where((r) => _matchesDate(r['logged_at'], cutoff, todayStr)).toList();
      }

      if (_includeGoals) {
        payload['goals'] = await db.query('goals');
        payload['milestones'] = await db.query('milestones');
      }

      if (_includeProjects) {
        payload['projects'] = await db.query('projects');
        payload['project_features'] = await db.query('project_features');
      }

      if (_includeRoadmaps) {
        payload['roadmaps'] = await db.query('roadmaps');
        payload['roadmap_stages'] = await db.query('roadmap_stages');
        payload['topics'] = await db.query('topics');
      }

      if (_includeHubNotes) {
        final hub = await db.query('hub_items');
        final notes = await db.query('notes');
        payload['hub_items'] = _scope == AiExportScope.allTime
            ? hub
            : hub.where((r) => _matchesDate(r['updated_at'], cutoff, todayStr)).toList();
        payload['notes'] = _scope == AiExportScope.allTime
            ? notes
            : notes.where((r) => _matchesDate(r['updated_at'], cutoff, todayStr)).toList();
      }

      if (_includeWheelOfLife) {
        final wheel = await db.query('wheel_of_life_snapshots', orderBy: 'date_str DESC');
        payload['wheel_of_life'] = _scope == AiExportScope.allTime
            ? wheel
            : wheel.where((r) => _matchesDate(r['date_str'], cutoff, todayStr)).toList();
      }

      final formatted = const JsonEncoder.withIndent('  ').convert(payload);
      await Clipboard.setData(ClipboardData(text: formatted));

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Selected data copied to clipboard for AI analysis!'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final textMuted = isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted;
    final primary = Theme.of(context).colorScheme.primary;

    final anySelected = _includeTasks ||
        _includeHabits ||
        _includeRoutine ||
        _includeFocus ||
        _includeHealth ||
        _includeGoals ||
        _includeProjects ||
        _includeRoadmaps ||
        _includeHubNotes ||
        _includeWheelOfLife;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
          border: Border(top: BorderSide(color: border)),
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenHorizontal,
          AppSpacing.md,
          AppSpacing.screenHorizontal,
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
                Icon(Icons.auto_awesome_outlined, size: 20, color: primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Export for AI Analysis',
                    style: AppTypography.title(color: textPrimary),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close, size: 20, color: textMuted),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pick a date range and the exact modules to copy as clean JSON.',
              style: AppTypography.caption(color: textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<AiExportScope>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: AiExportScope.today, label: Text('Today')),
                  ButtonSegment(value: AiExportScope.last7Days, label: Text('7 Days')),
                  ButtonSegment(value: AiExportScope.allTime, label: Text('All Time')),
                ],
                selected: {_scope},
                onSelectionChanged: (val) {
                  if (val.isNotEmpty) setState(() => _scope = val.first);
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _checkTile('Tasks', _includeTasks, (v) => setState(() => _includeTasks = v)),
                    _checkTile('Habits & Logs', _includeHabits, (v) => setState(() => _includeHabits = v)),
                    _checkTile('24-Hour Routine', _includeRoutine, (v) => setState(() => _includeRoutine = v)),
                    _checkTile('Focus Sessions', _includeFocus, (v) => setState(() => _includeFocus = v)),
                    _checkTile('Health, Meals & Workouts', _includeHealth, (v) => setState(() => _includeHealth = v)),
                    _checkTile('Goals & Milestones', _includeGoals, (v) => setState(() => _includeGoals = v)),
                    _checkTile('Projects & Features', _includeProjects, (v) => setState(() => _includeProjects = v)),
                    _checkTile('Learning Roadmaps', _includeRoadmaps, (v) => setState(() => _includeRoadmaps = v)),
                    _checkTile('Notes & Knowledge Hub', _includeHubNotes, (v) => setState(() => _includeHubNotes = v)),
                    _checkTile('Wheel of Life', _includeWheelOfLife, (v) => setState(() => _includeWheelOfLife = v)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: (!anySelected || _isExporting) ? null : _copyExport,
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: Text(_isExporting ? 'Preparing...' : 'Copy Selected to Clipboard'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _checkTile(String title, bool value, ValueChanged<bool> onChanged) {
    return CheckboxListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      value: value,
      onChanged: (v) => onChanged(v ?? false),
    );
  }
}
