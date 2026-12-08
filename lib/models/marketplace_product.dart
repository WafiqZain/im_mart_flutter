class MarketplaceProduct {
  const MarketplaceProduct({
    required this.id,
    required this.sellerId,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.price,
    required this.sellerDisplayName,
    required this.marketplaceType,
    required this.quantity,
    required this.condition,
    required this.pickupMethod,
    required this.status,
    required this.createdAt,
    required this.imageUrls,
    this.categoryName,
    this.meetingLocation,
    this.sellerPhone,
  });

  final String id;
  final String sellerId;
  final int categoryId;
  final String title;
  final String description;
  final double price;
  final String sellerDisplayName;
  final String marketplaceType;
  final int quantity;
  final String condition;
  final String pickupMethod;
  final String status;
  final DateTime createdAt;
  final List<String> imageUrls;
  final String? categoryName;
  final String? meetingLocation;
  final String? sellerPhone;

  bool get isDatabaseProduct => sellerId.isNotEmpty;
  String? get imageUrl => imageUrls.isEmpty ? null : imageUrls.first;

  String get formattedPrice {
    final amount = price == price.roundToDouble()
        ? price.toStringAsFixed(0)
        : price.toStringAsFixed(2);
    return 'RM $amount';
  }

  factory MarketplaceProduct.fromSupabase(Map<String, dynamic> row) {
    final rawImages = row['product_images'];
    final imageUrls = <String>[];
    if (rawImages is List) {
      for (final image in rawImages) {
        if (image is Map && image['image_url'] != null) {
          imageUrls.add(image['image_url'].toString());
        }
      }
    }

    final category = row['categories'];
    final profile = row['profiles'];

    return MarketplaceProduct(
      id: row['id'].toString(),
      sellerId: row['seller_id']?.toString() ?? '',
      categoryId: (row['category_id'] as num?)?.toInt() ?? 0,
      title: row['title']?.toString() ?? 'Untitled listing',
      description: row['description']?.toString() ?? '',
      price: (row['price'] as num?)?.toDouble() ?? 0,
      sellerDisplayName:
          row['seller_display_name']?.toString() ?? 'Unknown seller',
      marketplaceType: row['marketplace_type']?.toString() ?? 'OTHERS',
      quantity: (row['quantity'] as num?)?.toInt() ?? 1,
      condition: row['condition']?.toString() ?? 'Good',
      meetingLocation: row['meeting_location']?.toString(),
      pickupMethod: row['pickup_method']?.toString() ?? 'Meet-up',
      status: row['status']?.toString() ?? 'Available',
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.now(),
      categoryName: category is Map ? category['name']?.toString() : null,
      sellerPhone: profile is Map ? profile['phone_number']?.toString() : null,
      imageUrls: imageUrls,
    );
  }
}
