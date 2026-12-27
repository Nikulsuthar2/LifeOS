import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/models/task.dart';
import '../../core/providers/lifeos_sync.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/design_system.dart';
import '../../features/goals/providers/goal_provider.dart';
import '../../features/health/screens/health_screen.dart';
import '../../features/knowledge_hub/widgets/quick_capture_hub_sheet.dart';
import '../../features/notes/screens/note_edit_screen.dart';
import '../../features/tasks/providers/task_provider.dart';
import '../../features/tasks/screens/create_task_screen.dart';
import '../../features/track/habits/screens/habit_detail_screen.dart';

enum CaptureItemType {
  task('Task', Icons.check_circle_outline_rounded),
  habit('Habit', Icons.repeat_rounded),
  hub('Hub', Icons.inbox_rounded),
  note('Note', Icons.note_add_outlined),
  health('Health', Icons.favorite_border_rounded);

  final String label;
  final IconData icon;
  const CaptureItemType(this.label, this.icon);
}

/// shadcn / iOS-style unified capture sheet opened from the center + button.
class UnifiedCaptureSheet extends ConsumerStatefulWidget {
  const UnifiedCaptureSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const UnifiedCaptureSheet(),
    );
  }

  @override
  ConsumerState<UnifiedCaptureSheet> createState() => _UnifiedCaptureSheetState();
}

class _UnifiedCaptureSheetState extends ConsumerState<UnifiedCaptureSheet> {
  final _titleCtrl = TextEditingController();
  CaptureItemType _selectedType = CaptureItemType.task;
  String _dueOption = 'today'; // 'today', 'tomorrow', 'inbox'
  TaskPriority _priority = TaskPriority.medium;
  String? _selectedGoalId;
  bool _isSaving = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveTask() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty || _isSaving) return;

    setState(() => _isSaving = true);
    final now = DateTime.now();
    DateTime? dueDate;
    TaskStatus status = TaskStatus.todo;

    if (_dueOption == 'today') {
      dueDate = DateTime(now.year, now.month, now.day);
    } else if (_dueOption == 'tomorrow') {
      final tmrw = now.add(const Duration(days: 1));
      dueDate = DateTime(tmrw.year, tmrw.month, tmrw.day);
    } else {
      status = TaskStatus.inbox;
    }

    final task = TaskItem(
      id: const Uuid().v4(),
      title: title,
      status: status,
      priority: _priority,
      dueDate: dueDate,
      goalId: _selectedGoalId,
      createdAt: now,
      updatedAt: now,
    );

    await ref.read(taskRepositoryProvider).insertTask(task);
    LifeOsSync.invalidateTasks(ref);

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;

    final goals = ref.watch(goalsListProvider).value ?? [];
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        AppSpacing.md,
        AppSpacing.screenHorizontal,
        AppSpacing.xl + bottomInset,
      ),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        border: Border(top: BorderSide(color: border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: border,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text('Capture', style: AppTypography.title(color: textPrimary)),
                  ),
                  if (_selectedType == CaptureItemType.task)
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        CreateTaskScreen.open(context);
                      },
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: Icon(Icons.open_in_new_rounded, size: 15, color: primary),
                      label: Text(
                        'Capture in details',
                        style: AppTypography.caption(color: primary).copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Type Selector Pills
              AppFilterChipRow(
                children: CaptureItemType.values
                    .map(
                      (type) => AppFilterChip(
                        label: type.label,
                        selected: _selectedType == type,
                        onTap: () => setState(() => _selectedType = type),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: AppSpacing.lg),

              if (_selectedType == CaptureItemType.task) ...[
                TextField(
                  key: const Key('capture_title_field'),
                  controller: _titleCtrl,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _saveTask(),
                  decoration: const InputDecoration(
                    hintText: 'What needs to get done?',
                    labelText: 'Title',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppFilterChipRow(
                  children: [
                    AppFilterChip(
                      label: 'Today',
                      selected: _dueOption == 'today',
                      onTap: () => setState(() => _dueOption = 'today'),
                    ),
                    AppFilterChip(
                      label: 'Tomorrow',
                      selected: _dueOption == 'tomorrow',
                      onTap: () => setState(() => _dueOption = 'tomorrow'),
                    ),
                    AppFilterChip(
                      label: 'Inbox',
                      selected: _dueOption == 'inbox',
                      onTap: () => setState(() => _dueOption = 'inbox'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<TaskPriority>(
                        initialValue: _priority,
                        decoration: const InputDecoration(
                          labelText: 'Priority',
                          isDense: true,
                        ),
                        items: TaskPriority.values
                            .map((p) => DropdownMenuItem(value: p, child: Text(p.displayName)))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _priority = val);
                        },
                      ),
                    ),
                    if (goals.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          key: const Key('capture_goal_dropdown'),
                          initialValue: _selectedGoalId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Goal',
                            isDense: true,
                          ),
                          items: [
                            const DropdownMenuItem<String?>(value: null, child: Text('None')),
                            ...goals.map(
                              (g) => DropdownMenuItem<String?>(
                                value: g.id,
                                child: Text(g.title, overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          ],
                          onChanged: (val) => setState(() => _selectedGoalId = val),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
                  child: FilledButton(
                    key: const Key('capture_save_button'),
                    onPressed: _isSaving ? null : _saveTask,
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    ),
                    child: Text(_isSaving ? 'Saving...' : 'Save Task'),
                  ),
                ),
              ] else ...[
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      switch (_selectedType) {
                        case CaptureItemType.habit:
                          HabitDetailScreen.open(context, isNew: true);
                          break;
                        case CaptureItemType.hub:
                          QuickCaptureHubSheet.show(context);
                          break;
                        case CaptureItemType.note:
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const NoteEditScreen()));
                          break;
                        case CaptureItemType.health:
                          Navigator.push(context, MaterialPageRoute(builder: (_) => const HealthScreen()));
                          break;
                        case CaptureItemType.task:
                          break;
                      }
                    },
                    icon: Icon(_selectedType.icon, size: 18),
                    label: Text('Capture ${_selectedType.label}'),
                    style: FilledButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
