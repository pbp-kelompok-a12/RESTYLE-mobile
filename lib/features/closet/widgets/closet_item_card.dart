import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/clothing_item.dart';
import 'closet_photo.dart';

class ClosetItemCard extends StatelessWidget {
  const ClosetItemCard({
    required this.item,
    required this.imageUrl,
    required this.onTap,
    super.key,
  });

  final ClothingItem item;
  final String? imageUrl;
  final VoidCallback onTap;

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
