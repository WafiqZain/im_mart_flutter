import 'dart:typed_data';

import 'package:im_mart_new/core/constants/supabase_constants.dart';
import 'package:im_mart_new/models/category_model.dart';
import 'package:im_mart_new/models/marketplace_product.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProductService {
  ProductService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;
  static const String productImagesBucket =
      SupabaseConstants.productImagesBucket;

  static const String _productSelect =
      'id, seller_id, category_id, title, description, price, quantity, '
      'condition, meeting_location, pickup_method, status, created_at, '
      'marketplace_type, seller_display_name, categories(name), '
      'profiles!products_seller_id_fkey(full_name, phone_number), '
      'product_images(image_url)';

  Future<List<CategoryModel>> getCategories() async {
    final response = await _client
        .from('categories')
        .select('id, name')
        .order('name');
    return (response as List)
        .map((row) => CategoryModel.fromMap(
            Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  Future<List<MarketplaceProduct>> getProductsByMarketplace(
    String marketplaceType,
  ) async {
    final response = await _client
        .from('products')
        .select(_productSelect)
        .eq('marketplace_type', marketplaceType)
        .eq('status', 'Available')
        .order('created_at', ascending: false);
    return _mapProducts(response);
  }

  Future<List<MarketplaceProduct>> getMyProducts() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Please sign in first.');
    final response = await _client
        .from('products')
        .select(_productSelect)
        .eq('seller_id', user.id)
        .order('created_at', ascending: false);
    return _mapProducts(response);
  }

  Future<List<MarketplaceProduct>> getProductsByIds(List<String> ids) async {
    if (ids.isEmpty) return const [];
    final response = await _client
        .from('products')
        .select(_productSelect)
        .inFilter('id', ids)
        .order('created_at', ascending: false);
    return _mapProducts(response);
  }

  List<MarketplaceProduct> _mapProducts(dynamic response) {
    return (response as List)
        .map((row) => MarketplaceProduct.fromSupabase(
            Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  String suggestedSellerName(String marketplaceType) {
    if (marketplaceType == 'CSR') return '';
    final metadata = _client.auth.currentUser?.userMetadata;
    final fullName = metadata?['full_name']?.toString().trim();
    return (fullName == null || fullName.isEmpty) ? '' : fullName;
  }

  Future<String> createProduct({
    required int categoryId,
    required String marketplaceType,
    required String sellerDisplayName,
    required String title,
    required String description,
    required double price,
    required int quantity,
    required String condition,
    required String meetingLocation,
    required String pickupMethod,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Please sign in before publishing a listing.');
    }

    final row = await _client
        .from('products')
        .insert({
          'seller_id': user.id,
          'category_id': categoryId,
          'marketplace_type': marketplaceType,
          'seller_display_name': sellerDisplayName.trim(),
          'title': title.trim(),
          'description': description.trim(),
          'price': price,
          'quantity': quantity,
          'condition': condition,
          'meeting_location': meetingLocation.trim().isEmpty
              ? null
              : meetingLocation.trim(),
          'pickup_method': pickupMethod,
          'status': 'Available',
        })
        .select('id')
        .single();
    return row['id'].toString();
  }

  Future<String> uploadProductImage({
    required String productId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Please sign in before uploading an image.');
    }

    final cleanedExtension = extension.toLowerCase().replaceAll(
          RegExp(r'[^a-z0-9]'),
          '',
        );
    final safeExtension = cleanedExtension.isEmpty ? 'jpg' : cleanedExtension;
    final filePath =
        '${user.id}/$productId/${DateTime.now().millisecondsSinceEpoch}.$safeExtension';

    await _client.storage.from(productImagesBucket).uploadBinary(
          filePath,
          bytes,
          fileOptions: FileOptions(
            contentType: _contentTypeFor(safeExtension),
            upsert: false,
          ),
        );

    final publicUrl =
        _client.storage.from(productImagesBucket).getPublicUrl(filePath);
    try {
      await _client.from('product_images').insert({
        'product_id': productId,
        'image_url': publicUrl,
      });
    } catch (_) {
      await _client.storage.from(productImagesBucket).remove([filePath]);
      rethrow;
    }
    return publicUrl;
  }


  Future<void> updateProduct({
    required String productId,
    required int categoryId,
    required String sellerDisplayName,
    required String title,
    required String description,
    required double price,
    required int quantity,
    required String condition,
    required String meetingLocation,
    required String pickupMethod,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Please sign in first.');
    await _client.from('products').update({
      'category_id': categoryId,
      'seller_display_name': sellerDisplayName.trim(),
      'title': title.trim(),
      'description': description.trim(),
      'price': price,
      'quantity': quantity,
      'condition': condition,
      'meeting_location': meetingLocation.trim().isEmpty
          ? null
          : meetingLocation.trim(),
      'pickup_method': pickupMethod,
    }).eq('id', productId).eq('seller_id', user.id);
  }

  Future<void> updateStatus(String productId, String status) async {
    await _client
        .from('products')
        .update({'status': status}).eq('id', productId);
  }

  Future<void> deleteProduct(String productId) async {
    final imageRows = await _client
        .from('product_images')
        .select('image_url')
        .eq('product_id', productId);

    final paths = (imageRows as List)
        .map((row) => _storagePathFromPublicUrl(row['image_url']?.toString()))
        .whereType<String>()
        .toList();

    if (paths.isNotEmpty) {
      await _client.storage.from(productImagesBucket).remove(paths);
    }
    await _client.from('products').delete().eq('id', productId);
  }

  String? _storagePathFromPublicUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    final marker = '/storage/v1/object/public/$productImagesBucket/';
    final index = url.indexOf(marker);
    if (index < 0) return null;
    return Uri.decodeComponent(url.substring(index + marker.length));
  }

  String _contentTypeFor(String extension) {
    switch (extension) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      case 'jpeg':
      case 'jpg':
      default:
        return 'image/jpeg';
    }
  }
}
