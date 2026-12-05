import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/knowledge_hub.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../providers/knowledge_hub_provider.dart';
import '../repositories/knowledge_hub_repository.dart';

class SeasonEditorSheet extends ConsumerStatefulWidget {
  final HubSeason? existingSeason;

  const SeasonEditorSheet({super.key, this.existingSeason});

  static Future<void> show(BuildContext context, {HubSeason? existingSeason}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SeasonEditorSheet(existingSeason: existingSeason),
    );
  }

  @override
  ConsumerState<SeasonEditorSheet> createState() => _SeasonEditorSheetState();
}

class _SeasonEditorSheetState extends ConsumerState<SeasonEditorSheet> {
  final _titleController = TextEditingController();
  final _mainFocusController = TextEditingController();
  final _sideActivityController = TextEditingController();

  late DateTime _startDate;
  late DateTime _endDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.existingSeason;
    if (s != null) {
      _titleController.text = s.title;
      _mainFocusController.text = s.mainFocus;
      _sideActivityController.text = s.sideActivity;
      _startDate = s.startDate;
      _endDate = s.endDate;
    } else {
      _startDate = DateTime.now();
      _endDate = DateTime.now().add(const Duration(days: 21)); // 3-week default
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _mainFocusController.dispose();
    _sideActivityController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final mainFocus = _mainFocusController.text.trim();
    if (title.isEmpty || mainFocus.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter Season title and Main Focus')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final season = HubSeason(
        id: widget.existingSeason?.id ?? const Uuid().v4(),
        title: title,
        startDate: _startDate,
        endDate: _endDate,
        mainFocus: mainFocus,
        sideActivity: _sideActivityController.text.trim().isEmpty
            ? 'Light Reading'
            : _sideActivityController.text.trim(),
        status: 'active',
        createdAt: widget.existingSeason?.createdAt,
      );

      await ref.read(knowledgeHubRepositoryProvider).upsertSeason(season);
      invalidateKnowledgeHub(ref);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
        ? const Color(0xFF141416)
        : Colors.white;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161618) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, bottomInset + AppSpacing.lg),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.calendar_view_week_rounded, color: primary),
                const SizedBox(width: 8),
                Text(
                  widget.existingSeason == null ? 'Start New Season (2–4 Weeks)' : 'Edit Active Season',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Season Title (e.g., Season 02: AI & 3D)'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _mainFocusController,
              decoration: const InputDecoration(labelText: 'Main Focus (1 Project or Skill)'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _sideActivityController,
              decoration: const InputDecoration(labelText: 'Side Activity (1 Low-Energy Activity)'),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.date_range_rounded, size: 16),
                    label: Text('Start: ${DateFormat('MMM d').format(_startDate)}'),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _startDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setState(() {
                          _startDate = picked;
                          if (_endDate.isBefore(_startDate)) {
                            _endDate = _startDate.add(const Duration(days: 21));
                          }
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.event_rounded, size: 16),
                    label: Text('End: ${DateFormat('MMM d').format(_endDate)}'),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _endDate,
                        firstDate: _startDate,
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) setState(() => _endDate = picked);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _isSaving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: onPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  widget.existingSeason == null ? 'Launch Season' : 'Save Season',
                  style: TextStyle(fontWeight: FontWeight.w700, color: onPrimary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
