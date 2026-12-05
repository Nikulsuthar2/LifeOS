import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/knowledge_hub.dart';
import '../providers/knowledge_hub_provider.dart';
import '../repositories/knowledge_hub_repository.dart';
import 'one_in_one_out_dialog.dart';

class HubMoveActions {
  /// Attempts to move [item] to [HubZone.active] under [energyMode].
  /// If the slot is at WIP capacity, shows [OneInOneOutDialog] to swap an existing item out.
  static Future<bool> moveToActiveWithEnforcement({
    required BuildContext context,
    required WidgetRef ref,
    required HubItem item,
    required HubEnergyMode energyMode,
    String? seasonId,
  }) async {
    final repo = ref.read(knowledgeHubRepositoryProvider);
    final slotStatus = await repo.checkActiveSlot(
      energyMode,
      item.mediaType,
      excludeItemId: item.id,
    );

    if (slotStatus.isFull && slotStatus.occupants.isNotEmpty) {
      if (!context.mounted) return false;
      final choice = await OneInOneOutDialog.show(
        context,
        incomingItem: item,
        targetMode: energyMode,
        cap: slotStatus.cap!,
        occupants: slotStatus.occupants,
      );
      if (choice == null) return false;

      await repo.swapAndMoveToActive(
        incoming: item,
        outgoing: choice.outgoingItem,
        targetMode: energyMode,
        outgoingDestination: choice.destination,
        seasonId: seasonId,
      );
    } else {
      await repo.moveItem(
        item: item,
        targetZone: HubZone.active,
        energyMode: energyMode,
        seasonId: seasonId,
        markCompleted: false,
      );
    }

    invalidateKnowledgeHub(ref);
    return true;
  }

  /// Opens an Energy Mode picker (Deep Focus vs Light / Recharge) then moves to Active with enforcement.
  static Future<bool> promptEnergyModeAndActivate({
    required BuildContext context,
    required WidgetRef ref,
    required HubItem item,
    String? seasonId,
  }) async {
    final mode = await showModalBottomSheet<HubEnergyMode>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Choose Active Energy Mode',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Active Workbench is organized by energy mode, not topic.',
                style: TextStyle(fontSize: 12.5, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: const Icon(Icons.bolt_rounded, color: Color(0xFF6366F1)),
                title: const Text('Deep Focus', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Max 2 Projects, 1 Book, 1 Video/Course'),
                onTap: () => Navigator.pop(ctx, HubEnergyMode.deepFocus),
              ),
              const SizedBox(height: 6),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                leading: const Icon(Icons.spa_rounded, color: Color(0xFF10B981)),
                title: const Text('Light / Recharge', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Max 1 Book + casual Videos or Articles'),
                onTap: () => Navigator.pop(ctx, HubEnergyMode.lightRecharge),
              ),
            ],
          ),
        ),
      ),
    );

    if (mode == null || !context.mounted) return false;
    return moveToActiveWithEnforcement(
      context: context,
      ref: ref,
      item: item,
      energyMode: mode,
      seasonId: seasonId,
    );
  }

  /// Opens Topic Category picker and files [item] into [HubZone.vault].
  static Future<bool> promptTopicAndFileToVault({
    required BuildContext context,
    required WidgetRef ref,
    required HubItem item,
  }) async {
    final repo = ref.read(knowledgeHubRepositoryProvider);
    final categories = await repo.getTopicCategories();
    if (!context.mounted) return false;

    final selectedTopic = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'File to Vault — Pick Topic',
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: categories.map((cat) {
                    return ListTile(
                      leading: CircleAvatar(
                        radius: 8,
                        backgroundColor: Color(cat.color),
                      ),
                      title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      onTap: () => Navigator.pop(ctx, cat.name),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (selectedTopic == null) return false;
    await repo.moveItem(
      item: item,
      targetZone: HubZone.vault,
      topicCategory: selectedTopic,
      markCompleted: false,
    );
    invalidateKnowledgeHub(ref);
    return true;
  }
}
