import 'dart:typed_data';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../models/wishlist_item.dart';

class WishlistService {
  final ApiClient _apiClient = ApiClient();

  Future<List<WishlistItem>> getItems() async {
    final response = await _apiClient.getList(
      ApiConstants.wishlist,
      authenticated: true,
    );
    return response.map(WishlistItem.fromJson).toList();
  }

  Future<WishlistItem> getItemDetail(int id) async {
    final response = await _apiClient.get(
      '${ApiConstants.wishlist}$id/',
      authenticated: true,
    );
    return WishlistItem.fromJson(response);
  }

  Future<WishlistItem> createItem({
    required String name,
    required String category,
    required String color,
    String material = '',
    String brand = '',
    String link = '',
    int price = 0,
    String styleTag = '',
    DateTime? targetDate,
    Uint8List? photoBytes,
    String? photoFilename,
  }) async {
    final fields = <String, String>{
      'name': name,
      'category': category,
      'color': color,
      'material': material,
      'brand': brand,
      'link': link,
      'price': price.toString(),
      'style_tag': styleTag,
    };
    if (targetDate != null) {
      fields['target_date'] = targetDate.toIso8601String().split('T').first;
    }

    if (photoBytes != null &&
        photoFilename != null &&
        photoFilename.isNotEmpty) {
      final response = await _apiClient.postMultipart(
        ApiConstants.wishlist,
        fields: fields,
        fileField: 'photo',
        fileBytes: photoBytes,
        fileName: photoFilename,
        authenticated: true,
      );
      return WishlistItem.fromJson(response);
    }

    final response = await _apiClient.post(
      ApiConstants.wishlist,
      body: fields,
      authenticated: true,
    );
    return WishlistItem.fromJson(response);
  }

  Future<WishlistItem> updateItem({
    required int id,
    required String name,
    required String category,
    required String color,
    String material = '',
    String brand = '',
    String link = '',
    int price = 0,
    String styleTag = '',
    DateTime? targetDate,
    Uint8List? photoBytes,
    String? photoFilename,
  }) async {
    final url = '${ApiConstants.wishlist}$id/';
    final fields = <String, String>{
      'name': name,
      'category': category,
      'color': color,
      'material': material,
      'brand': brand,
      'link': link,
      'price': price.toString(),
      'style_tag': styleTag,
      'target_date':
          targetDate != null ? targetDate.toIso8601String().split('T').first : '',
    };

    if (photoBytes != null &&
        photoFilename != null &&
        photoFilename.isNotEmpty) {
      final response = await _apiClient.patchMultipart(
        url,
        fields: fields,
        fileField: 'photo',
        fileBytes: photoBytes,
        fileName: photoFilename,
        authenticated: true,
      );
      return WishlistItem.fromJson(response);
    }

    final response = await _apiClient.patch(
      url,
      body: fields,
      authenticated: true,
    );
    return WishlistItem.fromJson(response);
  }

  Future<void> deleteItem(int id) async {
    await _apiClient.delete(
      '${ApiConstants.wishlist}$id/',
      authenticated: true,
    );
  }
}