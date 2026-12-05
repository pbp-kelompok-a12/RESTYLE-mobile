import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/closet_filters.dart';
import 'closet_category_chips.dart';
import 'closet_filter_button.dart';
import 'closet_search_field.dart';

class ClosetListHeader extends StatelessWidget {
  const ClosetListHeader({
    required this.itemCount,
    required this.shownCount,
    required this.filters,
    required this.searchController,
    required this.onSearchChanged,
    required this.onCategorySelected,
    required this.onFilterPressed,
    super.key,
  });

  final int itemCount;
  final int shownCount;
  final ClosetFilters filters;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String?> onCategorySelected;
  final VoidCallback onFilterPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitleAndCount(),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ClosetSearchField(
                  controller: searchController,
                  onChanged: onSearchChanged,
                ),
              ),
              const SizedBox(width: 8),
              ClosetFilterButton(
                selectedCount: filters.selectedFilterCount,
                onPressed: onFilterPressed,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClosetCategoryChips(
            selectedCategory: filters.category,
            onSelected: onCategorySelected,
          ),
        ],
      ),
    );
  }

  Widget _buildTitleAndCount() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: const TextSpan(
            style: TextStyle(
              color: AppColors.azureSanMarino,
              fontSize: 25,
              fontWeight: FontWeight.w700,
            ),
            children: [
              TextSpan(text: 'Welcome to your\n'),
              TextSpan(
                text: 'closet!',
                style: TextStyle(
                  color: AppColors.azureSanMarino,
                  backgroundColor: AppColors.yellowPeachYellow,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.yellowPeachYellow,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            child: Text(
              filters.hasActiveFilters
                  ? '$shownCount of $itemCount items'
                  : '$itemCount ${itemCount == 1 ? 'item' : 'items'}',
              style: const TextStyle(
                color: AppColors.azureSanMarino,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
