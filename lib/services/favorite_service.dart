import 'package:im_mart_new/models/marketplace_product.dart';
import 'package:im_mart_new/services/product_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FavoriteService {
  FavoriteService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<Set<String>> getFavoriteProductIds() async {
    final user = _client.auth.currentUser;
    if (user == null) return {};
    final data = await _client
        .from('favorites')
        .select('product_id')
        .eq('user_id', user.id);
    return (data as List)
        .map((row) => row['product_id'].toString())
        .toSet();
  }

  Future<bool> isFavorite(String productId) async {
    final user = _client.auth.currentUser;
    if (user == null) return false;
    final rows = await _client
        .from('favorites')
        .select('product_id')
        .eq('user_id', user.id)
        .eq('product_id', productId)
        .limit(1);
    return (rows as List).isNotEmpty;
  }

  Future<void> setFavorite(String productId, bool favorite) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Please sign in first.');
    if (favorite) {
      await _client.from('favorites').upsert(
        {'user_id': user.id, 'product_id': productId},
        onConflict: 'user_id,product_id',
      );
    } else {
      await _client
          .from('favorites')
          .delete()
          .eq('user_id', user.id)
          .eq('product_id', productId);
    }
  }

  Future<List<MarketplaceProduct>> getFavoriteProducts() async {
    final ids = (await getFavoriteProductIds()).toList();
    return ProductService(client: _client).getProductsByIds(ids);
  }
}
