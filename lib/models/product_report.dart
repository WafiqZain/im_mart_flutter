class ProductReport {
  final String id;
  final String productId;
  final String reporterId;
  final String reason;
  final String? description;
  final String status;
  final String? adminNotes;
  final DateTime? reviewedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProductReport({
    required this.id,
    required this.productId,
    required this.reporterId,
    required this.reason,
    this.description,
    required this.status,
    this.adminNotes,
    this.reviewedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ProductReport.fromMap(Map<String, dynamic> map) {
    return ProductReport(
      id: map['id'] as String,
      productId: map['product_id'] as String,
      reporterId: map['reporter_id'] as String,
      reason: map['reason'] as String,
      description: map['description'] as String?,
      status: map['status'] as String? ?? 'pending',
      adminNotes: map['admin_notes'] as String?,
      reviewedAt: map['reviewed_at'] != null
          ? DateTime.parse(map['reviewed_at'] as String)
          : null,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }
}