import 'package:im_mart_new/models/product_report.dart';
import 'package:im_mart_new/services/auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ReportService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Submit a new report for a listing.
  /// Throws a friendly exception if the user has already reported this listing.
  Future<void> submitReport({
    required String productId,
    required String reason,
    String? description,
  }) async {
    final user = AuthService.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to submit a report.');
    }

    // Check for duplicate report (defensive — the DB also enforces this)
    final existing = await _supabase
        .from('product_reports')
        .select('id')
        .eq('product_id', productId)
        .eq('reporter_id', user.id)
        .maybeSingle();

    if (existing != null) {
      throw Exception('You have already reported this listing.');
    }

    await _supabase.from('product_reports').insert({
      'product_id': productId,
      'reporter_id': user.id,
      'reason': reason,
      'description': (description?.trim().isEmpty ?? true)
          ? null
          : description!.trim(),
      'status': 'pending',
    });
  }

  /// Check if the current user has already reported a listing.
  Future<bool> hasReported(String productId) async {
    final user = AuthService.currentUser;
    if (user == null) return false;

    final result = await _supabase
        .from('product_reports')
        .select('id')
        .eq('product_id', productId)
        .eq('reporter_id', user.id)
        .maybeSingle();

    return result != null;
  }

  /// (Admin) Fetch all reports, newest first.
  Future<List<ProductReport>> getAllReports() async {
    final response = await _supabase
        .from('product_reports')
        .select()
        .order('created_at', ascending: false);

    return (response as List)
        .map((row) => ProductReport.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  /// (Admin) Update report status and optional notes.
  Future<void> updateReportStatus({
    required String reportId,
    required String newStatus,
    String? adminNotes,
  }) async {
    await _supabase.from('product_reports').update({
      'status': newStatus,
      'admin_notes': adminNotes,
      'reviewed_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', reportId);
  }
}