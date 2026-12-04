import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class ClosetCategoryChips extends StatelessWidget {
  const ClosetCategoryChips({
    required this.selectedCategory,
    required this.onSelected,
    super.key,
  });

  final String? selectedCategory;
  final ValueChanged<String?> onSelected;

  static const categories = <(String?, String)>[
    (null, 'All'),
    ('top', 'Top'),
    ('bottom', 'Bottom'),
    ('shoes', 'Shoes'),
    ('accessories', 'Accessories'),
    ('outerwear', 'Outerwear'),
    ('dresses', 'Dresses'),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (value, label) = categories[index];
          final selected = value == selectedCategory;
          return ChoiceChip(
            label: Text(label),
            selected: selected,
            onSelected: (_) => onSelected(value),
            showCheckmark: false,
            labelStyle: TextStyle(
              color: selected
                  ? AppColors.azureSanMarino
                  : AppColors.azureDolphin,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              fontSize: 13,
            ),
            selectedColor: AppColors.yellowPeachYellow,
            backgroundColor: AppColors.whiteSolid,
            side: BorderSide(
              color: selected
                  ? AppColors.azureSanMarino
                  : AppColors.orangePearlBrush,
            ),
            shape: const StadiumBorder(),
            padding: const EdgeInsets.symmetric(horizontal: 6),
          );
        },
      ),
    );
  }
}
