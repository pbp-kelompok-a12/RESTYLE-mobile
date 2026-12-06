import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/wishlist_item.dart';

class WishlistItemCard extends StatelessWidget {
  const WishlistItemCard({
    required this.item,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final WishlistItem item;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Color _parseHex(String hex) {
    final clean = hex.replaceAll('#', '');
    if (clean.length == 6) {
      return Color(int.parse('FF$clean', radix: 16));
    }
    return AppColors.azureSanMarino;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onView,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.whiteSolid,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.azureMartinique, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: AppColors.azureMartinique6,
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: AppColors.orangeLinen,
                    child: item.photoUrl.isNotEmpty
                        ? Image.network(
                            item.photoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _fallbackChameleon(),
                          )
                        : _fallbackChameleon(),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    right: 44,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: item.hasMatch
                              ? AppColors.pillWashingBg
                              : AppColors.pillReadyBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          item.hasMatch
                              ? 'Similar Item Found'
                              : 'No Similar Item Found',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: item.hasMatch
                                ? AppColors.pillWashingText
                                : AppColors.pillReadyText,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Material(
                      color: AppColors.white84,
                      shape: const CircleBorder(),
                      child: PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        icon: const Icon(
                          Icons.more_horiz_rounded,
                          size: 20,
                          color: AppColors.azureMartinique,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(
                            color: AppColors.azureMartinique,
                            width: 1.2,
                          ),
                        ),
                        onSelected: (value) {
                          if (value == 'view') onView();
                          if (value == 'edit') onEdit();
                          if (value == 'delete') onDelete();
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'view',
                            child: Text('View details'),
                          ),
                          PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit item'),
                          ),
                          PopupMenuItem(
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
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.azureMartinique,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _tagPill(label: item.category),
                      _tagPill(
                        label: item.color,
                        dotColor: _parseHex(item.colorHex),
                      ),
                      if (item.styleTag.isNotEmpty)
                        _tagPill(label: item.styleTag),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tagPill({required String label, Color? dotColor}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.orangeLinen,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.orangePearlBrush),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.azureMartinique.withValues(alpha: 0.35),
                ),
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.azureMartinique,
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackChameleon() {
    return Center(
      child: Image.network(
        'https://aulia-nur51-restyle.pws.cs.ui.ac.id/static/img/bunglon_hires.png',
        width: 68,
        height: 68,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(
          Icons.shopping_bag_outlined,
          size: 40,
          color: AppColors.azureSanMarino,
        ),
      ),
    );
  }
}