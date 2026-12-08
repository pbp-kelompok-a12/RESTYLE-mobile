import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/closet_filters.dart';

class ClosetFilterSheet extends StatefulWidget {
  const ClosetFilterSheet({required this.filters, super.key});

  final ClosetFilters filters;

  @override
  State<ClosetFilterSheet> createState() => _ClosetFilterSheetState();
}

class _ClosetFilterSheetState extends State<ClosetFilterSheet> {
  static const _colors = <(String, String)>[
    ('white', 'White'),
    ('black', 'Black'),
    ('gray', 'Gray'),
    ('beige', 'Beige'),
    ('brown', 'Brown'),
    ('red', 'Red'),
    ('orange', 'Orange'),
    ('yellow', 'Yellow'),
    ('pink', 'Pink'),
    ('green', 'Green'),
    ('blue', 'Blue'),
    ('purple', 'Purple'),
  ];
  static const _styles = <String>[
    'Casual',
    'Formal',
    'Street',
    'Minimal',
    'Sporty',
    'Party',
    'Cozy',
    'Vintage',
  ];
  static const _colorValues = <String, Color>{
    'white': Color(0xFFFFFFFF),
    'black': Color(0xFF111111),
    'gray': Color(0xFF9AA0A6),
    'beige': Color(0xFFD9C3A0),
    'brown': Color(0xFF944E18),
    'red': Color(0xFFA6231B),
    'orange': Color(0xFFE8893A),
    'yellow': Color(0xFFF2D45C),
    'pink': Color(0xFFE88AC0),
    'green': Color(0xFF9CC24B),
    'blue': Color(0xFF3375B5),
    'purple': Color(0xFF9567DB),
  };

  late String? _color = widget.filters.color;
  late String? _style = widget.filters.style;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.orangePearlBrush,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Filter your closet',
                    style: TextStyle(
                      color: AppColors.azureMartinique,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _color = null;
                    _style = null;
                  }),
                  child: const Text('Clear'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Color', style: _sectionStyle),
            const SizedBox(height: 10),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: _colors.map((entry) {
                final (value, label) = entry;
                final selected = _color == value;
                return FilterChip(
                  avatar: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: _colorValues[value],
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.azureMartinique6),
                    ),
                  ),
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) =>
                      setState(() => _color = selected ? null : value),
                  showCheckmark: false,
                  selectedColor: AppColors.yellowPeachYellow,
                  backgroundColor: AppColors.whiteSolid,
                  side: BorderSide(
                    color: selected
                        ? AppColors.azureSanMarino
                        : AppColors.orangePearlBrush,
                  ),
                  labelStyle: const TextStyle(
                    color: AppColors.azureMartinique,
                    fontSize: 13,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            const Text('Style', style: _sectionStyle),
            const SizedBox(height: 10),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: _styles.map((style) {
                final selected = _style == style;
                return ChoiceChip(
                  label: Text(style),
                  selected: selected,
                  onSelected: (_) =>
                      setState(() => _style = selected ? null : style),
                  showCheckmark: false,
                  selectedColor: AppColors.yellowPeachYellow,
                  backgroundColor: AppColors.whiteSolid,
                  side: BorderSide(
                    color: selected
                        ? AppColors.azureSanMarino
                        : AppColors.orangePearlBrush,
                  ),
                  labelStyle: const TextStyle(
                    color: AppColors.azureMartinique,
                    fontSize: 13,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(
                  widget.filters.copyWith(
                    color: _color,
                    style: _style,
                    clearColor: _color == null,
                    clearStyle: _style == null,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.azureSanMarino,
                  foregroundColor: AppColors.whiteSolid,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Show results'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _sectionStyle = TextStyle(
    color: AppColors.azureMartinique,
    fontSize: 15,
    fontWeight: FontWeight.w700,
  );
}
