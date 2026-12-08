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
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => onSelected(value),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.yellowPeachYellow
                      : AppColors.whiteSolid,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: selected
                        ? AppColors.azureSanMarino
                        : AppColors.orangePearlBrush,
                  ),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected
                        ? AppColors.azureSanMarino
                        : AppColors.azureMartinique,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
