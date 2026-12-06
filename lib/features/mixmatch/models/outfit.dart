class Outfit {
  const Outfit({
    required this.id,
    required this.name,
    required this.notes,
    required this.tags,
    required this.top,
    required this.bottom,
    required this.shoes,
    required this.accessories,
    required this.outerwear,
    required this.dresses,
  });

  final int id;
  final String name;
  final String notes;
  final List<String> tags;

  final int? top;
  final int? bottom;
  final int? shoes;
  final List<int> accessories;
  final int? outerwear;
  final int? dresses;

  factory Outfit.fromJson(Map<String, dynamic> json) {
    return Outfit(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      notes: (json['notes'] as String?) ?? '',
      tags: (json['tags'] as List<dynamic>? ?? []).cast<String>(),
      top: (json['top'] as num?)?.toInt(),
      bottom: (json['bottom'] as num?)?.toInt(),
      shoes: (json['shoes'] as num?)?.toInt(),
      accessories: (json['accessories'] as List<dynamic>? ?? [])
          .map((value) => (value as num).toInt())
          .toList(),
      outerwear: (json['outerwear'] as num?)?.toInt(),
      dresses: (json['dresses'] as num?)?.toInt(),
    );
  }

  int? itemFor(String slot) {
    return switch (slot) {
      'top' => top,
      'bottom' => bottom,
      'shoes' => shoes,
      'outerwear' => outerwear,
      'dresses' => dresses,
      _ => null,
    };
  }
}
