import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../closet/models/clothing_item.dart';
import '../models/outfit.dart';

class MixmatchService {
  MixmatchService({ApiClient? client})
      : _api = client ?? ApiClient();

  final ApiClient _api;

  // Mengambil seluruh pakaian dari Closet
  Future<List<ClothingItem>> getCloset() async {
    final data = await _api.getList(
      ApiConstants.closet,
      authenticated: true,
    );

    return data.map(ClothingItem.fromJson).toList();
  }

  // Mengambil daftar outfit tersimpan
  Future<List<Outfit>> getOutfits() async {
    final data = await _api.getList(
      ApiConstants.mixmatch,
      authenticated: true,
    );

    return data.map(Outfit.fromJson).toList();
  }

  // Membuat outfit baru.
  Future<Outfit> create(
    Map<String, dynamic> data,
  ) async {
    final response = await _api.post(
      ApiConstants.mixmatch,
      body: data,
      authenticated: true,
    );

    return Outfit.fromJson(response);
  }

  // Memperbarui outfit menggunakan PATCH
  Future<Outfit> update(
    int id,
    Map<String, dynamic> data,
  ) async {
    final response = await _api.patch(
      '${ApiConstants.mixmatch}$id/',
      body: data,
      authenticated: true,
    );

    return Outfit.fromJson(response);
  }

  // Menghapus outfit
  Future<void> delete(int id) async {
    await _api.delete(
      '${ApiConstants.mixmatch}$id/',
      authenticated: true,
    );
  }

  // Membagikan outfit ke Community
  Future<void> share(int id) async {
    await _api.post(
      '${ApiConstants.mixmatch}$id/share/',
      authenticated: true,
    );
  }
}
