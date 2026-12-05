import '../../../core/constants/api_constants.dart';
import '../models/clothing_item.dart';

abstract final class ClosetImageUrl {
  static String? resolve(ClothingItem item) {
    final value = item.photoUrl?.trim().isNotEmpty == true
        ? item.photoUrl!.trim()
        : item.photo?.trim();
    if (value == null || value.isEmpty) return null;

    final uri = Uri.tryParse(value);
    if (uri == null) return null;
    if (uri.hasScheme) return value;
    return Uri.parse(ApiConstants.baseUrl).resolve(value).toString();
  }
}
