import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/cosmic_widgets.dart';
import '../../journal/providers/journal_provider.dart';
import '../../journal/screens/journal_screen.dart';
import '../../notes/providers/note_provider.dart';
import '../../notes/screens/note_edit_screen.dart';

enum _NotesJournalFilter { all, notes, journal }

/// Unified Notes & Journal view inside the Hub.
class NotesJournalView extends ConsumerStatefulWidget {
  const NotesJournalView({super.key});

  @override
  ConsumerState<NotesJournalView> createState() => _NotesJournalViewState();
}

class _NotesJournalViewState extends ConsumerState<NotesJournalView> {
  _NotesJournalFilter _filter = _NotesJournalFilter.all;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final notesAsync = ref.watch(notesListProvider);
    final journalAsync = ref.watch(journalEntriesProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 110),
      children: [
        // Filter + Quick Create Row
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Wrap(
              spacing: 6,
              children: [
                ChoiceChip(
                  key: const Key('hub_nj_filter_all'),
                  label: const Text('All'),
                  selected: _filter == _NotesJournalFilter.all,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _filter = _NotesJournalFilter.all),
                ),
                ChoiceChip(
                  key: const Key('hub_nj_filter_notes'),
                  label: const Text('Notes'),
                  selected: _filter == _NotesJournalFilter.notes,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _filter = _NotesJournalFilter.notes),
                ),
                ChoiceChip(
                  key: const Key('hub_nj_filter_journal'),
                  label: const Text('Journal'),
                  selected: _filter == _NotesJournalFilter.journal,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() => _filter = _NotesJournalFilter.journal),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NoteEditScreen()),
                  ).then((_) => ref.invalidate(notesListProvider)),
                  icon: const Icon(Icons.note_add_outlined, size: 17),
                  label: const Text('Note'),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const JournalScreen()),
                  ).then((_) => ref.invalidate(journalEntriesProvider)),
                  icon: const Icon(Icons.auto_stories_outlined, size: 17),
                  label: const Text('Journal'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // Notes Section
        if (_filter == _NotesJournalFilter.all || _filter == _NotesJournalFilter.notes) ...[
          Text(
            'NOTES',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          notesAsync.when(
            data: (notes) {
              if (notes.isEmpty) {
                return const CosmicCard(
                  padding: EdgeInsets.all(14),
                  child: Text('No notes yet.'),
                );
              }
              return Column(
                children: notes.map((note) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: CosmicCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => NoteEditScreen(note: note)),
                      ).then((_) => ref.invalidate(notesListProvider)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (note.isPinned) ...[
                                Icon(Icons.push_pin_rounded, size: 14, color: primary),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: Text(
                                  note.title,
                                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                                ),
                              ),
                              Text(
                                note.folder,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                ),
                              ),
                            ],
                          ),
                          if (note.content.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              note.content,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error loading notes: $e'),
          ),
          const SizedBox(height: AppSpacing.md),
        ],

        // Journal Reflections Section
        if (_filter == _NotesJournalFilter.all || _filter == _NotesJournalFilter.journal) ...[
          Text(
            'DAILY REFLECTIONS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          journalAsync.when(
            data: (entries) {
              if (entries.isEmpty) {
                return const CosmicCard(
                  padding: EdgeInsets.all(14),
                  child: Text('No journal entries yet.'),
                );
              }
              return Column(
                children: entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: CosmicCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const JournalScreen()),
                      ).then((_) => ref.invalidate(journalEntriesProvider)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                entry.dateStr,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  entry.mood,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (entry.wentWell.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              entry.wentWell,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error loading journal: $e'),
          ),
        ],
      ],
    );
  }
}
