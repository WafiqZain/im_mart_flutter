enum AccountApprovalStatus {
  pending,
  approved,
  rejected,
  unknown,
}

class AccountAccess {
  const AccountAccess({
    required this.status,
    required this.emailVerified,
    required this.role,
    this.rejectionReason,
  });

  final AccountApprovalStatus status;
  final bool emailVerified;
  final String role;
  final String? rejectionReason;

  bool get canUseStudentApp =>
      role == 'student' &&
      emailVerified &&
      status == AccountApprovalStatus.approved;

  bool get canUseAdminApp =>
      role == 'admin' &&
      status == AccountApprovalStatus.approved;

  bool get canUseCombinedApp => canUseStudentApp || canUseAdminApp;

  factory AccountAccess.fromMap(Map<String, dynamic> data) {
    final statusText = (data['approval_status'] as String? ?? '').toLowerCase();
    final status = switch (statusText) {
      'pending' => AccountApprovalStatus.pending,
      'approved' => AccountApprovalStatus.approved,
      'rejected' => AccountApprovalStatus.rejected,
      _ => AccountApprovalStatus.unknown,
    };

    return AccountAccess(
      status: status,
      emailVerified: data['email_verified'] as bool? ?? false,
      role: (data['role'] as String? ?? 'student').toLowerCase(),
      rejectionReason: data['rejection_reason'] as String?,
    );
  }
}

class AccountApprovalException implements Exception {
  const AccountApprovalException(this.message);

  final String message;

  @override
  String toString() => message;
}
