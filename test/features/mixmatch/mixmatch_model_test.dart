import 'package:flutter_test/flutter_test.dart';
import 'package:restyle_mobile/features/mixmatch/models/outfit.dart';

void main() {
  group('Outfit JSON Parsing', () {
    test('converts Django JSON to Outfit', () {
      final json = <String, dynamic>{
        'id': 30,
        'name': 'Campus Outfit',
        'notes': 'For college',
        'tags': ['Casual', 'Minimal'],
        'top': 13,
        'bottom': 19,
        'shoes': 14,
        'accessories': [21, 22],
        'outerwear': null,
        'dresses': null,
      };

      final outfit = Outfit.fromJson(json);

      expect(outfit.id, 30);
      expect(outfit.name, 'Campus Outfit');
      expect(outfit.notes, 'For college');
      expect(outfit.tags, ['Casual', 'Minimal']);
      expect(outfit.top, 13);
      expect(outfit.bottom, 19);
      expect(outfit.shoes, 14);
      expect(outfit.accessories, [21, 22]);
      expect(outfit.outerwear, isNull);
      expect(outfit.dresses, isNull);
    });

    test('supports empty optional fields', () {
      final outfit = Outfit.fromJson({
        'id': 31,
        'name': 'Simple Outfit',
        'top': 13,
        'bottom': null,
        'shoes': null,
        'outerwear': null,
        'dresses': null,
      });

      expect(outfit.notes, '');
      expect(outfit.tags, isEmpty);
      expect(outfit.accessories, isEmpty);
    });

    test('returns correct item for each slot', () {
      final outfit = Outfit.fromJson({
        'id': 32,
        'name': 'Test',
        'top': 13,
        'bottom': 19,
        'shoes': 14,
      });

      expect(outfit.itemFor('top'), 13);
      expect(outfit.itemFor('bottom'), 19);
      expect(outfit.itemFor('shoes'), 14);
      expect(outfit.itemFor('outerwear'), isNull);
      expect(outfit.itemFor('invalid'), isNull);
    });
  });
}