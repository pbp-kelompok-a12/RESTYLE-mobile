import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class ClosetFilterButton extends StatelessWidget {
  const ClosetFilterButton({
    required this.selectedCount,
    required this.onPressed,
    super.key,
  });

  final int selectedCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.tune_rounded, size: 19),
      label: Text(selectedCount == 0 ? 'Filter' : 'Filter ($selectedCount)'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.azureSanMarino,
        backgroundColor: AppColors.whiteSolid,
        side: const BorderSide(color: AppColors.orangePearlBrush),
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}
