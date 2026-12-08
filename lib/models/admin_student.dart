class AdminStudent {
  const AdminStudent({
    required this.id,
    required this.fullName,
    required this.email,
    required this.studentId,
    required this.phoneNumber,
    required this.approvalStatus,
    required this.emailVerified,
    required this.createdAt,
    this.rejectionReason,
  });

  final String id;
  final String fullName;
  final String email;
  final String studentId;
  final String phoneNumber;
  final String approvalStatus;
  final bool emailVerified;
  final DateTime createdAt;
  final String? rejectionReason;

  String get initial {
    final name = fullName.trim();
    return name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
  }

  factory AdminStudent.fromMap(Map<String, dynamic> data) {
    return AdminStudent(
      id: data['id'] as String,
      fullName: data['full_name'] as String? ?? 'Unnamed Student',
      email: data['email'] as String? ?? '',
      studentId: data['student_id'] as String? ?? '',
      phoneNumber: data['phone_number'] as String? ?? '',
      approvalStatus:
          (data['approval_status'] as String? ?? 'pending').toLowerCase(),
      emailVerified: data['email_verified'] as bool? ?? false,
      createdAt: DateTime.tryParse(data['created_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      rejectionReason: data['rejection_reason'] as String?,
    );
  }
}

class AdminDashboardStats {
  const AdminDashboardStats({
    required this.pending,
    required this.approved,
    required this.rejected,
  });

  final int pending;
  final int approved;
  final int rejected;

  static const empty = AdminDashboardStats(
    pending: 0,
    approved: 0,
    rejected: 0,
  );
}
