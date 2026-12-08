class ProductModel {
  final String id;
  final String sellerId;
  final int categoryId;
  final String title;
  final String description;
  final double price;
  final int quantity;
  final String condition;
  final String? meetingLocation;
  final String pickupMethod;
  final String status;
  final DateTime createdAt;
  final String categoryName;
  final String sellerName;
  final String? sellerPhone;
  final List<String> imageUrls;

  const ProductModel({
    required this.id,
    required this.sellerId,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.price,
    required this.quantity,
    required this.condition,
    this.meetingLocation,
    required this.pickupMethod,
    required this.status,
    required this.createdAt,
    required this.categoryName,
    required this.sellerName,
    this.sellerPhone,
    required this.imageUrls,
  });

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    final category = map['categories'];
    final seller = map['profiles'];
    final rawImages = (map['product_images'] as List?) ?? const [];
    final sortedImages = rawImages.whereType<Map<String, dynamic>>().toList()
      ..sort((a, b) => ((a['sort_order'] as num?)?.toInt() ?? 0)
          .compareTo((b['sort_order'] as num?)?.toInt() ?? 0));

    return ProductModel(
      id: map['id'] as String,
      sellerId: map['seller_id'] as String,
      categoryId: (map['category_id'] as num).toInt(),
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      condition: map['condition'] as String? ?? 'Good',
      meetingLocation: map['meeting_location'] as String?,
      pickupMethod: map['pickup_method'] as String? ?? 'Meet-up',
      status: map['status'] as String? ?? 'Available',
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
      categoryName: category is Map ? category['name'] as String? ?? 'Other' : 'Other',
      sellerName: seller is Map ? seller['full_name'] as String? ?? 'Seller' : 'Seller',
      sellerPhone: seller is Map ? seller['phone_number'] as String? : null,
      imageUrls: sortedImages
          .map((image) => image['image_url'] as String?)
          .whereType<String>()
          .toList(),
    );
  }

  String get formattedPrice => 'RM ${price.toStringAsFixed(2)}';
  String? get thumbnailUrl => imageUrls.isEmpty ? null : imageUrls.first;
}
