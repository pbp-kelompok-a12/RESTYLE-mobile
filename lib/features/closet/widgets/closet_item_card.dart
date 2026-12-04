import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/clothing_item.dart';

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
            boxShadow: const [
              BoxShadow(
                color: AppColors.azureMartinique6,
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: imageUrl == null
                      ? const _PhotoFallback()
                      : Image.network(
                          imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const _PhotoFallback(),
                          loadingBuilder: (_, child, progress) =>
                              progress == null
                              ? child
                              : const _PhotoFallback(isLoading: true),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.azureMartinique,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: _parseColor(item.colorHex),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.orangePearlBrush,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            item.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.azureDolphin,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Text(
                          item.color,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.azureDolphin,
                            fontSize: 11,
                          ),
                        ),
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
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback({this.isLoading = false});

  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.orangePearlBrush.withValues(alpha: 0.45),
      child: Center(
        child: isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(
                Icons.checkroom_rounded,
                size: 42,
                color: AppColors.azure57,
              ),
      ),
    );
  }
}
