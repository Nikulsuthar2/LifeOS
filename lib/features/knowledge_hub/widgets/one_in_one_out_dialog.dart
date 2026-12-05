import 'package:flutter/material.dart';
import '../../../core/models/knowledge_hub.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';

class OneInOneOutChoice {
  final HubItem outgoingItem;
  final HubZone destination; // waitingRoom or archive

  const OneInOneOutChoice({
    required this.outgoingItem,
    required this.destination,
  });
}

/// Enforces the One-In, One-Out rule whenever an Active Energy Mode slot is full.
class OneInOneOutDialog extends StatefulWidget {
  final HubItem incomingItem;
  final HubEnergyMode targetMode;
  final int cap;
  final List<HubItem> occupants;

  const OneInOneOutDialog({
    super.key,
    required this.incomingItem,
    required this.targetMode,
    required this.cap,
    required this.occupants,
  });

  static Future<OneInOneOutChoice?> show(
    BuildContext context, {
    required HubItem incomingItem,
    required HubEnergyMode targetMode,
    required int cap,
    required List<HubItem> occupants,
  }) {
    return showDialog<OneInOneOutChoice>(
      context: context,
      builder: (ctx) => OneInOneOutDialog(
        incomingItem: incomingItem,
        targetMode: targetMode,
        cap: cap,
        occupants: occupants,
      ),
    );
  }

  @override
  State<OneInOneOutDialog> createState() => _OneInOneOutDialogState();
}

class _OneInOneOutDialogState extends State<OneInOneOutDialog> {
  late HubItem _selectedOutgoing;
  HubZone _destination = HubZone.waitingRoom;

  @override
  void initState() {
    super.initState();
    _selectedOutgoing = widget.occupants.first;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final onPrimary = ThemeData.estimateBrightnessForColor(primary) == Brightness.light
        ? const Color(0xFF141416)
        : Colors.white;

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF18181B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.swap_horiz_rounded, color: AppColors.warning, size: 20),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'One-In, One-Out Limit',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.targetMode.label} allows max ${widget.cap} ${widget.incomingItem.mediaType.label.toLowerCase()}${widget.cap > 1 ? 's' : ''}. '
              'To activate "${widget.incomingItem.title}", pick an active item to move out first:',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'SWAP OUT ITEM',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
              ),
            ),
            const SizedBox(height: 6),
            ...widget.occupants.map((occ) {
              final selected = occ.id == _selectedOutgoing.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  onTap: () => setState(() => _selectedOutgoing = occ),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: selected
                          ? primary.withValues(alpha: 0.12)
                          : (isDark ? const Color(0xFF222227) : const Color(0xFFF7F7FA)),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? primary
                            : (isDark ? const Color(0xFF2E2E34) : const Color(0xFFE4E4E7)),
                        width: selected ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                          size: 18,
                          color: selected ? primary : (isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                occ.title,
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                              ),
                              if (occ.progress.isNotEmpty)
                                Text(
                                  'Progress: ${occ.progress}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'MOVE OUT TO',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _buildDestChip(
                    label: 'Waiting Room',
                    icon: Icons.queue_rounded,
                    isSelected: _destination == HubZone.waitingRoom,
                    onTap: () => setState(() => _destination = HubZone.waitingRoom),
                    primary: primary,
                    onPrimary: onPrimary,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildDestChip(
                    label: 'Archive',
                    icon: Icons.inventory_2_rounded,
                    isSelected: _destination == HubZone.archive,
                    onTap: () => setState(() => _destination = HubZone.archive),
                    primary: primary,
                    onPrimary: onPrimary,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.pop(
              context,
              OneInOneOutChoice(
                outgoingItem: _selectedOutgoing,
                destination: _destination,
              ),
            );
          },
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: onPrimary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Swap & Activate', style: TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }

  Widget _buildDestChip({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required Color primary,
    required Color onPrimary,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? primary
              : (isDark ? const Color(0xFF222227) : const Color(0xFFF7F7FA)),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? primary : (isDark ? const Color(0xFF2E2E34) : const Color(0xFFE4E4E7)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: isSelected ? onPrimary : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? onPrimary : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
