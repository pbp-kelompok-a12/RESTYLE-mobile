import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/post.dart';
import 'add_to_wishlist_button.dart';

Future<void> showTaggedItemDetail(
  BuildContext context,
  CommunityTaggedItem item,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => TaggedItemDetail(item: item),
  );
}

class TaggedItemDetail extends StatelessWidget {
  const TaggedItemDetail({required this.item, super.key});

  final CommunityTaggedItem item;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.whiteSolid,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Clothing image and close button.
              Stack(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.orangeLinen,
                      border: Border.all(color: AppColors.orangePearlBrush),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: item.photoUrl != null && item.photoUrl!.isNotEmpty
                          ? Image.network(
                              item.photoUrl!,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => _imagePlaceholder(),
                            )
                          : _imagePlaceholder(),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Material(
                      color: AppColors.whiteSolid,
                      elevation: 3,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.azureMartinique,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Clothing name.
              Text(
                item.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.azureMartinique,
                ),
              ),

              const SizedBox(height: 18),

              // Clothing information.
              _detailRow('Category', item.category),
              _detailRow('Color', item.color),
              _detailRow('Material', item.material),

              if (item.styles.isNotEmpty)
                _detailRow('Style', item.styles.join(', ')),

              if (item.store.isNotEmpty) _detailRow('Store', item.store),

              if (item.purchaseLink.isNotEmpty)
                _detailRow('Link', item.purchaseLink),

              const SizedBox(height: 18),

              // Existing wishlist and ownership integration.
              AddToWishlistButton(item: item),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return const Center(
      child: Icon(
        Icons.checkroom_rounded,
        color: AppColors.azurePoloBlue,
        size: 64,
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.azureDolphin,
                fontSize: 15,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(
                color: AppColors.azureMartinique,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
