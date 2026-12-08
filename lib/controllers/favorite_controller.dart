import 'package:im_mart_new/services/favorite_service.dart';

class FavoriteController {
  FavoriteController({FavoriteService? service})
      : _service = service ?? FavoriteService();

  final FavoriteService _service;

  Future<Set<String>> loadIds() => _service.getFavoriteProductIds();

  Future<bool> toggle({
    required String productId,
    required bool currentlySaved,
  }) async {
    final next = !currentlySaved;
    await _service.setFavorite(productId, next);
    return next;
  }
}
