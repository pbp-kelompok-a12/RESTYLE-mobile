import 'clothing_item.dart';

/// Client-side filters for the closet list API, which currently has no
/// filtering query parameters.
class ClosetFilters {
  const ClosetFilters({this.query = '', this.category, this.color, this.style});

  final String query;
  final String? category;
  final String? color;
  final String? style;

  bool get hasActiveFilters =>
      query.trim().isNotEmpty ||
      category != null ||
      color != null ||
      style != null;

  int get selectedFilterCount =>
      (category == null ? 0 : 1) +
      (color == null ? 0 : 1) +
      (style == null ? 0 : 1);

  ClosetFilters copyWith({
    String? query,
    String? category,
    String? color,
    String? style,
    bool clearCategory = false,
    bool clearColor = false,
    bool clearStyle = false,
  }) {
    return ClosetFilters(
      query: query ?? this.query,
      category: clearCategory ? null : category ?? this.category,
      color: clearColor ? null : color ?? this.color,
      style: clearStyle ? null : style ?? this.style,
    );
  }

  List<ClothingItem> apply(List<ClothingItem> items) {
    final normalizedQuery = query.trim().toLowerCase();
    return items
        .where((item) {
          if (category != null && item.category != category) return false;
          if (color != null && item.color != color) return false;
          if (style != null && !item.styles.contains(style)) return false;
          if (normalizedQuery.isEmpty) return true;

          return item.name.toLowerCase().contains(normalizedQuery) ||
              item.store.toLowerCase().contains(normalizedQuery) ||
              item.material.toLowerCase().contains(normalizedQuery);
        })
        .toList(growable: false);
  }
}
