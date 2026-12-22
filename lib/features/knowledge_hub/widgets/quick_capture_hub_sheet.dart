import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/knowledge_hub.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../providers/knowledge_hub_provider.dart';
import '../repositories/knowledge_hub_repository.dart';

/// 5-Second Capture modal (and editor for existing HubItems).
class QuickCaptureHubSheet extends ConsumerStatefulWidget {
  final HubItem? existingItem;
  final HubZone initialZone;
  final HubMediaType? initialMediaType;

  const QuickCaptureHubSheet({
    super.key,
    this.existingItem,
    this.initialZone = HubZone.inbox,
    this.initialMediaType,
  });

  static Future<void> show(
    BuildContext context, {
    HubItem? existingItem,
    HubZone initialZone = HubZone.inbox,
    HubMediaType? initialMediaType,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => QuickCaptureHubSheet(
        existingItem: existingItem,
        initialZone: initialZone,
        initialMediaType: initialMediaType,
      ),
    );
  }

  @override
  ConsumerState<QuickCaptureHubSheet> createState() => _QuickCaptureHubSheetState();
}

class _QuickCaptureHubSheetState extends ConsumerState<QuickCaptureHubSheet> {
  final _titleController = TextEditingController();
  final _urlController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _noteController = TextEditingController();
  final _progressController = TextEditingController();
  final _tagsController = TextEditingController();

  late HubMediaType _mediaType;
  late HubZone _zone;
  String? _iconName;
  String? _topicCategory;
  bool _showAdvanced = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    if (item != null) {
      _titleController.text = item.title;
      _urlController.text = item.url ?? '';
      _imageUrlController.text = item.imageUrl ?? '';
      _noteController.text = item.takeawayNote;
      _progressController.text = item.progress;
      _tagsController.text = item.tags.join(', ');
      _mediaType = item.mediaType;
      _zone = item.zone;
      _iconName = item.iconName;
      _topicCategory = item.topicCategory;
      _showAdvanced = true;
    } else {
      _mediaType = widget.initialMediaType ?? HubMediaType.article;
      _zone = widget.initialZone;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    _imageUrlController.dispose();
    _noteController.dispose();
    _progressController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(knowledgeHubRepositoryProvider);
      final tags = _tagsController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      final urlText = _urlController.text.trim();
      final imageText = _imageUrlController.text.trim();
      final item = widget.existingItem != null
          ? widget.existingItem!.copyWith(
              title: title,
              url: urlText.isEmpty ? null : urlText,
              clearUrl: urlText.isEmpty,
              imageUrl: imageText.isEmpty ? null : imageText,
              clearImageUrl: imageText.isEmpty,
              iconName: _iconName,
              clearIconName: _iconName == null,
              mediaType: _mediaType,
              zone: _zone,
              topicCategory: _topicCategory,
              clearTopicCategory: _topicCategory == null,
              takeawayNote: _noteController.text.trim(),
              progress: _progressController.text.trim(),
              tags: tags,
              updatedAt: DateTime.now(),
            )
          : HubItem(
              id: const Uuid().v4(),
              title: title,
              url: urlText.isEmpty ? null : urlText,
              imageUrl: imageText.isEmpty ? null : imageText,
              iconName: _iconName,
              mediaType: _mediaType,
              zone: _zone,
              topicCategory: _topicCategory,
              takeawayNote: _noteController.text.trim(),
              progress: _progressController.text.trim(),
              tags: tags,
            );

      await repo.upsertItem(item);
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
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final categoriesAsync = ref.watch(hubTopicCategoriesProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
      ),
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, bottomInset + AppSpacing.lg),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF333338) : const Color(0xFFD4D4D8),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Icon(Icons.bolt_rounded, color: primary, size: 22),
                const SizedBox(width: 8),
                Text(
                  widget.existingItem == null
                      ? 'Add to ${_zone == HubZone.vault ? '03 Vault' : '00 Inbox'}'
                      : 'Edit Hub Item',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Save to Zone selector (Inbox vs Vault)
            Row(
              children: [
                Text(
                  'Zone:',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('00 Inbox', style: TextStyle(fontSize: 12)),
                  selected: _zone == HubZone.inbox,
                  onSelected: (_) => setState(() => _zone = HubZone.inbox),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('03 Vault (Bucket / Watchlist)', style: TextStyle(fontSize: 12)),
                  selected: _zone == HubZone.vault,
                  onSelected: (_) => setState(() => _zone = HubZone.vault),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Title
            TextField(
              controller: _titleController,
              autofocus: widget.existingItem == null,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
              ),
              decoration: const InputDecoration(
                hintText: 'Title (e.g., Free 3D textures or DDIA)',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Media Type & Custom Icon Dropdowns
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<HubMediaType>(
                    initialValue: _mediaType,
                    isDense: true,
                    decoration: const InputDecoration(labelText: 'Type'),
                    items: HubMediaType.values
                        .map(
                          (type) => DropdownMenuItem(
                            value: type,
                            child: Row(
                              children: [
                                Icon(type.icon, size: 16, color: type.color),
                                const SizedBox(width: 8),
                                Text(type.label, style: const TextStyle(fontSize: 13)),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _mediaType = val);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String?>(
                    initialValue: HubItem.customIcons.containsKey(_iconName) ? _iconName : null,
                    isDense: true,
                    decoration: const InputDecoration(labelText: 'Icon'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Default', style: TextStyle(fontSize: 13)),
                      ),
                      ...HubItem.customIcons.entries.map(
                        (entry) => DropdownMenuItem<String?>(
                          value: entry.key,
                          child: Row(
                            children: [
                              Icon(entry.value, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                entry.key[0].toUpperCase() + entry.key.substring(1),
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    onChanged: (val) => setState(() => _iconName = val),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Save to Zone selector (Inbox vs Vault)
            Row(
              children: [
                Text(
                  'Zone:',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('00 Inbox', style: TextStyle(fontSize: 12)),
                  selected: _zone == HubZone.inbox,
                  onSelected: (_) => setState(() => _zone = HubZone.inbox),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('03 Vault (Bucket / Watchlist)', style: TextStyle(fontSize: 12)),
                  selected: _zone == HubZone.vault,
                  onSelected: (_) => setState(() => _zone = HubZone.vault),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Takeaway Note
            TextField(
              controller: _noteController,
              maxLines: 2,
              style: TextStyle(
                fontSize: 13.5,
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
              ),
              decoration: const InputDecoration(
                hintText: 'Takeaway note (e.g., "free 3D textures from IG reel")',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // URL (optional)
            TextField(
              controller: _urlController,
              keyboardType: TextInputType.url,
              style: TextStyle(
                fontSize: 13.5,
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
              ),
              decoration: const InputDecoration(
                hintText: 'URL / YouTube / Web link (optional)',
                prefixIcon: Icon(Icons.link_rounded, size: 18),
              ),
            ),

            if (_mediaType == HubMediaType.book || _showAdvanced) ...[
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _imageUrlController,
                keyboardType: TextInputType.url,
                style: TextStyle(
                  fontSize: 13.5,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                ),
                decoration: InputDecoration(
                  hintText: _mediaType == HubMediaType.book
                      ? 'Book Cover Image URL (optional)'
                      : 'Cover / Thumbnail Image URL (optional)',
                  prefixIcon: const Icon(Icons.image_outlined, size: 18),
                ),
              ),
            ],

            // Optional Details toggle
            if (!_showAdvanced)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _showAdvanced = true),
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: const Text('Add Topic, Tags or Progress', style: TextStyle(fontSize: 12.5)),
                ),
              ),

            if (_showAdvanced) ...[
              const SizedBox(height: AppSpacing.sm),
              categoriesAsync.when(
                data: (cats) => DropdownButtonFormField<String?>(
                  initialValue: cats.any((c) => c.name == _topicCategory) ? _topicCategory : null,
                  decoration: const InputDecoration(labelText: 'Topic Category'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('None')),
                    ...cats.map((c) => DropdownMenuItem<String?>(value: c.name, child: Text(c.name))),
                  ],
                  onChanged: (val) => setState(() => _topicCategory = val),
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _progressController,
                      style: const TextStyle(fontSize: 13),
                      decoration: const InputDecoration(
                        hintText: 'Progress (e.g., Ch. 2)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _tagsController,
                      style: const TextStyle(fontSize: 13),
                      decoration: const InputDecoration(
                        hintText: 'Tags (comma-separated)',
                      ),
                    ),
                  ),
                ],
              ),
            ],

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
                  widget.existingItem == null ? 'Capture to Inbox' : 'Save Changes',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: onPrimary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
