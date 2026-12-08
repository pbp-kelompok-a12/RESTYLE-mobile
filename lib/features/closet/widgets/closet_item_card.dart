import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/clothing_item.dart';
import 'closet_photo.dart';

class ClosetItemCard extends StatelessWidget {
  const ClosetItemCard({
    required this.item,
    required this.imageUrl,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onChangeStatus,
    this.isActionPending = false,
    super.key,
  });

  final ClothingItem item;
  final String? imageUrl;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onChangeStatus;
  final bool isActionPending;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.whiteSolid,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.azurePoloBlue),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: AppColors.orangeLinen),
                    ClosetPhoto(imageUrl: imageUrl),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: _StatusBadge(status: item.status),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Material(
                        color: AppColors.white84,
                        shape: const CircleBorder(),
                        child: PopupMenuButton<String>(
                          enabled: !isActionPending,
                          tooltip: 'Item options',
                          padding: EdgeInsets.zero,
                          icon: const Icon(
                            Icons.more_horiz_rounded,
                            size: 22,
                            color: AppColors.azureSanMarino,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(
                              color: AppColors.azurePoloBlue,
                            ),
                          ),
                          onSelected: (action) {
                            switch (action) {
                              case 'view':
                                onTap();
                                break;
                              case 'edit':
                                onEdit();
                                break;
                              case 'toggle_status':
                                onChangeStatus();
                                break;
                              case 'delete':
                                onDelete();
                                break;
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'view',
                              child: Text('View details'),
                            ),
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit item'),
                            ),
                            if (_hasManualStatus)
                              PopupMenuItem(
                                value: 'toggle_status',
                                child: Text(
                                  item.status == 'ready'
                                      ? 'Change to In The Wash'
                                      : 'Change to Ready',
                                ),
                              ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                'Delete',
                                style: TextStyle(color: AppColors.redCherry),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.azurePoloBlue),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.azureMartinique,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        _tag(_capitalize(item.category)),
                        _tag(
                          _capitalize(item.color),
                          leading: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: _parseColor(item.colorHex),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.azureMartinique6,
                              ),
                            ),
                          ),
                        ),
                        if (item.styles.isNotEmpty) _tag(item.styles.first),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _parseColor(String value) {
    final parsed = int.tryParse(value.replaceFirst('#', ''), radix: 16);
    return parsed == null
        ? AppColors.orangePearlBrush
        : Color(0xFF000000 | parsed);
  }

  String _capitalize(String value) =>
      value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';

  bool get _hasManualStatus =>
      item.category == 'shoes' || item.category == 'accessories';

  Widget _tag(String label, {Widget? leading}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: AppColors.orangeLinen,
      border: Border.all(color: AppColors.orangePearlBrush),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leading != null) ...[leading, const SizedBox(width: 5)],
        Text(
          label,
          style: const TextStyle(
            color: AppColors.azureDolphin,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final isReady = status == 'ready';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isReady ? AppColors.greenEcoLeaf : AppColors.azureStBlue,
        border: isReady ? null : Border.all(color: AppColors.azureSanMarino),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          isReady ? 'Ready' : 'In the wash',
          style: TextStyle(
            color: isReady ? AppColors.whiteSolid : AppColors.azureSanMarino,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
