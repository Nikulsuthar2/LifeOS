import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/knowledge_hub.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../providers/knowledge_hub_provider.dart';
import '../repositories/knowledge_hub_repository.dart';
import 'hub_move_actions.dart';
import 'season_editor_sheet.dart';

class FinishSeasonSheet extends ConsumerStatefulWidget {
  final HubSeason season;

  const FinishSeasonSheet({super.key, required this.season});

  static Future<void> show(BuildContext context, HubSeason season) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => FinishSeasonSheet(season: season),
    );
  }

  @override
  ConsumerState<FinishSeasonSheet> createState() => _FinishSeasonSheetState();
}

class _FinishSeasonSheetState extends ConsumerState<FinishSeasonSheet> {
  bool _moveIncompleteToWaiting = false;
  bool _startNewSeason = true;
  final Set<String> _selectedWaitingIdsToPull = {};
  bool _isProcessing = false;

  Future<void> _finish() async {
    setState(() => _isProcessing = true);
    try {
      final repo = ref.read(knowledgeHubRepositoryProvider);
      final waitingItems = await repo.getItemsByZone(HubZone.waitingRoom);
      final toPull = waitingItems.where((i) => _selectedWaitingIdsToPull.contains(i.id)).toList();

      await repo.finishSeason(
        seasonId: widget.season.id,
        moveIncompleteToWaitingRoom: _moveIncompleteToWaiting,
      );

      invalidateKnowledgeHub(ref);

      if (!mounted) return;
      Navigator.pop(context);

      for (final item in toPull) {
        if (!mounted) break;
        await HubMoveActions.promptEnergyModeAndActivate(
          context: context,
          ref: ref,
          item: item,
        );
      }

      if (_startNewSeason && mounted) {
        await SeasonEditorSheet.show(context);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
        ? const Color(0xFF141416)
        : Colors.white;
    final activeAsync = ref.watch(activeHubItemsProvider);
    final waitingAsync = ref.watch(waitingRoomHubItemsProvider);

    final activeItems = activeAsync.value ?? [];
    final completedCount = activeItems.where((i) => i.isCompleted).length;
    final incompleteCount = activeItems.length - completedCount;
    final waitingItems = waitingAsync.value ?? [];

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161618) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xl),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Finish "${widget.season.title}"',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$completedCount completed active item(s) will be moved to 04 Archive. '
                '$incompleteCount incomplete item(s) remain.',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Return incomplete Active items to Waiting Room', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                value: _moveIncompleteToWaiting,
                onChanged: (val) => setState(() => _moveIncompleteToWaiting = val),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Start a new Season right after', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                value: _startNewSeason,
                onChanged: (val) => setState(() => _startNewSeason = val),
              ),
              if (waitingItems.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'PULL FROM WAITING ROOM (OPTIONAL)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                  ),
                ),
                const SizedBox(height: 6),
                ...waitingItems.take(5).map((item) {
                  final checked = _selectedWaitingIdsToPull.contains(item.id);
                  return CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: checked,
                    title: Text(item.title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                    subtitle: Text(item.mediaType.label, style: const TextStyle(fontSize: 11.5)),
                    onChanged: (val) {
                      setState(() {
                        if (val == true) {
                          _selectedWaitingIdsToPull.add(item.id);
                        } else {
                          _selectedWaitingIdsToPull.remove(item.id);
                        }
                      });
                    },
                  );
                }),
              ],
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _isProcessing ? null : _finish,
                  style: FilledButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: onPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    'Finish & Archive Season',
                    style: TextStyle(fontWeight: FontWeight.w700, color: onPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
