import 'package:im_mart_new/models/admin_student.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminStudentService {
  AdminStudentService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  Future<AdminDashboardStats> loadStats() async {
    final rows = await _client
        .from('profiles')
        .select('approval_status, email_verified')
        .eq('role', 'student');

    var pending = 0;
    var approved = 0;
    var rejected = 0;

    for (final raw in rows) {
      final row = raw as Map<String, dynamic>;
      switch ((row['approval_status'] as String? ?? '').toLowerCase()) {
        case 'pending':
          if (row['email_verified'] == true) pending++;
          break;
        case 'approved':
          approved++;
          break;
        case 'rejected':
          rejected++;
          break;
      }
    }

    return AdminDashboardStats(
      pending: pending,
      approved: approved,
      rejected: rejected,
    );
  }

  Future<List<AdminStudent>> loadStudents(String status) async {
    const fields =
        'id, full_name, email, student_id, phone_number, '
        'approval_status, email_verified, created_at, rejection_reason';

    final List<Map<String, dynamic>> rows;
    if (status == 'pending') {
      rows = await _client
          .from('profiles')
          .select(fields)
          .eq('role', 'student')
          .eq('approval_status', status)
          .eq('email_verified', true)
          .order('created_at', ascending: false);
    } else {
      rows = await _client
          .from('profiles')
          .select(fields)
          .eq('role', 'student')
          .eq('approval_status', status)
          .order('created_at', ascending: false);
    }

    return rows.map(AdminStudent.fromMap).toList();
  }

  Future<void> approve(String userId) async {
    await _client.rpc(
      'admin_approve_student',
      params: {'target_user_id': userId},
    );
  }

  Future<void> reject(String userId, {String? reason}) async {
    await _client.rpc(
      'admin_reject_student',
      params: {
        'target_user_id': userId,
        'reason': reason,
      },
    );
  }

  Future<void> returnToPending(String userId) async {
    await _client.rpc(
      'admin_return_student_to_pending',
      params: {'target_user_id': userId},
    );
  }
}
