class MatchedClosetItem {
  final int? id;
  final String name;
  final String photoUrl;

  const MatchedClosetItem({
    this.id,
    required this.name,
    required this.photoUrl,
  });

  factory MatchedClosetItem.fromJson(Map<String, dynamic> json) {
    return MatchedClosetItem(
      id: (json['id'] as num?)?.toInt(),
      name: (json['name'] as String?) ?? '',
      photoUrl: (json['photo_url'] as String?) ?? '',
    );
  }
}

class WishlistItem {
  final int id;
  final String name;
  final String category;
  final String color;
  final String colorHex;
  final String material;
  final String brand;
  final String link;
  final int price;
  final String formattedPrice;
  final String photoUrl;
  final String styleTag;
  final DateTime? targetDate;
  final bool hasMatch;
  final List<MatchedClosetItem> matchedItems;

  const WishlistItem({
    required this.id,
    required this.name,
    required this.category,
    required this.color,
    required this.colorHex,
    required this.material,
    required this.brand,
    required this.link,
    required this.price,
    required this.formattedPrice,
    required this.photoUrl,
    required this.styleTag,
    required this.targetDate,
    required this.hasMatch,
    required this.matchedItems,
  });

  factory WishlistItem.fromJson(Map<String, dynamic> json) {
    final rawPrice = (json['price'] as num?)?.toInt() ?? 0;
    final rawMatches = (json['matched_items'] as List<dynamic>?) ?? const [];

    return WishlistItem(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      color: (json['color'] as String?) ?? '',
      colorHex: (json['color_hex'] as String?) ?? '#3F6699',
      material: (json['material'] as String?) ?? '',
      brand: (json['brand'] as String?) ?? '',
      link: (json['link'] as String?) ?? '',
      price: rawPrice,
      formattedPrice:
          (json['formatted_price'] as String?) ?? _formatRupiah(rawPrice),
      photoUrl: (json['photo_url'] as String?) ?? '',
      styleTag: (json['style_tag'] as String?) ?? '',
      targetDate: (json['target_date'] == null ||
              (json['target_date'] as String).isEmpty)
          ? null
          : DateTime.tryParse(json['target_date'] as String),
      hasMatch: (json['has_match'] as bool?) ?? false,
      matchedItems: rawMatches
          .map((e) =>
              MatchedClosetItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  static String _formatRupiah(int value) {
    final str = value.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }
}