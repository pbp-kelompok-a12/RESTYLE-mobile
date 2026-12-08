import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../models/clothing_item.dart';
import 'closet_photo.dart';

class ClosetItemDetailContent extends StatelessWidget {
  const ClosetItemDetailContent({
    required this.item,
    required this.imageUrl,
    super.key,
  });

  final ClothingItem item;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.whiteSolid,
            border: Border.all(color: AppColors.azurePoloBlue),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: ClosetPhoto(imageUrl: imageUrl, iconSize: 64),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: _StatusBadge(status: item.status),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                item.name,
                style: const TextStyle(
                  color: AppColors.azureMartinique,
                  fontSize: 25,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Tag(label: _displayValue(item.category)),
                  _Tag(
                    label: _displayValue(item.color),
                    leading: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: _parseColor(item.colorHex),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.azureMartinique6),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _InfoSection(
                title: 'Details',
                rows: [
                  _InfoRow('Material', _displayValue(item.material)),
                  _InfoRow('Store / brand', _displayValue(item.store)),
                  _InfoRow('Date purchased', _formatDate(item.datePurchased)),
                  _InfoRow('Price', _formatPrice(item.price)),
                  _InfoRow('Purchase link', _displayValue(item.purchaseLink)),
                ],
              ),
              const SizedBox(height: 20),
              _TagSection(title: 'Style', values: item.styles),
              const SizedBox(height: 18),
              _TagSection(title: 'Season', values: item.seasons),
              const SizedBox(height: 18),
              _TagSection(title: 'Weather', values: item.weather),
            ],
          ),
        ),
      ],
    );
  }

  static String _displayValue(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '—';
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }

  static Color _parseColor(String value) {
    final parsed = int.tryParse(value.replaceFirst('#', ''), radix: 16);
    return parsed == null
        ? AppColors.orangePearlBrush
        : Color(0xFF000000 | parsed);
  }

  static String _formatDate(DateTime? value) {
    if (value == null) return '—';
    final date = value.toLocal();
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  static String _formatPrice(int? value) {
    if (value == null) return '—';
    final digits = value.toString();
    final groups = <String>[];
    for (var end = digits.length; end > 0; end -= 3) {
      final start = (end - 3).clamp(0, digits.length);
      groups.insert(0, digits.substring(start, end));
    }
    return 'Rp ${groups.join('.')}';
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({required this.title, required this.rows});

  final String title;
  final List<_InfoRow> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.whiteSolid,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.azurePoloBlue),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.azureMartinique,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          ...rows.map(
            (row) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      row.label,
                      style: const TextStyle(
                        color: AppColors.azureDolphin,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 5,
                    child: SelectableText(
                      row.value,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: AppColors.azureMartinique,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final ready = status == 'ready';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ready ? AppColors.greenEcoLeaf : AppColors.azureStBlue,
        borderRadius: BorderRadius.circular(999),
        border: ready ? null : Border.all(color: AppColors.azureSanMarino),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Text(
          ready ? 'Ready' : 'In the wash',
          style: TextStyle(
            color: ready ? AppColors.whiteSolid : AppColors.azureSanMarino,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _TagSection extends StatelessWidget {
  const _TagSection({required this.title, required this.values});

  final String title;
  final List<String> values;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.azureMartinique,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 9),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: values.isEmpty
              ? const [_Tag(label: '—')]
              : values.map((value) => _Tag(label: value)).toList(),
        ),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, this.leading});

  final String label;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.orangeLinen,
        border: Border.all(color: AppColors.orangePearlBrush),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 7)],
          Text(
            label,
            style: const TextStyle(
              color: AppColors.azureDolphin,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
