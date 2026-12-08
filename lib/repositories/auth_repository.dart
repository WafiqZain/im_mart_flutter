import 'package:im_mart_new/core/utils/college_email.dart';
import 'package:im_mart_new/models/account_access.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepository {
  AuthRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  User? get currentUser => _client.auth.currentUser;

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: CollegeEmail.normalize(email),
      password: password,
    );

    try {
      final access = await getCurrentAccountAccess();
      final denialMessage = _denialMessage(access);
      if (denialMessage != null) {
        await _client.auth.signOut();
        throw AccountApprovalException(denialMessage);
      }

      return response;
    } on AccountApprovalException {
      rethrow;
    } catch (_) {
      await _client.auth.signOut();
      throw const AccountApprovalException(
        'Your registration profile could not be verified. Please contact the administrator.',
      );
    }
  }

  Future<AccountAccess> getCurrentAccountAccess() async {
    final user = currentUser;
    if (user == null) {
      throw StateError('No authenticated user.');
    }

    final data = await _client
        .from('profiles')
        .select(
          'approval_status, email_verified, role, rejection_reason',
        )
        .eq('id', user.id)
        .single();

    return AccountAccess.fromMap(data);
  }

  Future<bool> hasApprovedStudentSession() async {
    if (currentUser == null) return false;

    try {
      final access = await getCurrentAccountAccess();
      if (access.canUseStudentApp) return true;
    } catch (_) {
      // A missing/inaccessible profile must never enter the marketplace.
    }

    await _client.auth.signOut();
    return false;
  }

  Future<bool> hasAuthorizedSession() async {
    if (currentUser == null) return false;

    try {
      final access = await getCurrentAccountAccess();
      if (access.canUseCombinedApp) return true;
    } catch (_) {
      // Invalid or inaccessible profiles are signed out below.
    }

    await _client.auth.signOut();
    return false;
  }

  Future<AuthResponse> register({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
  }) {
    final normalizedEmail = CollegeEmail.normalize(email);
    final studentId = CollegeEmail.studentIdFrom(normalizedEmail);
    return _client.auth.signUp(
      email: normalizedEmail,
      password: password,
      data: {
        'full_name': fullName.trim(),
        'username': studentId,
        'student_id': studentId,
        'phone_number': phoneNumber.trim(),
        'email': normalizedEmail,
      },
    );
  }

  String? _denialMessage(AccountAccess access) {
    if (access.role == 'admin') {
      switch (access.status) {
        case AccountApprovalStatus.approved:
          return null;
        case AccountApprovalStatus.pending:
          return 'Your administrator account is awaiting approval.';
        case AccountApprovalStatus.rejected:
          return 'Administrator access has been rejected or revoked.';
        case AccountApprovalStatus.unknown:
          return 'Administrator access status is unavailable.';
      }
    }

    if (access.role != 'student') {
      return 'This account does not have a valid IM Mart role.';
    }

    if (!access.emailVerified) {
      return 'Please verify your college email before signing in.';
    }

    switch (access.status) {
      case AccountApprovalStatus.approved:
        return null;
      case AccountApprovalStatus.pending:
        return 'Your email has been verified. Your registration is still awaiting administrator approval.';
      case AccountApprovalStatus.rejected:
        final reason = access.rejectionReason?.trim();
        return reason == null || reason.isEmpty
            ? 'Your registration was rejected by the administrator. Please contact the administrator for assistance.'
            : 'Your registration was rejected: $reason';
      case AccountApprovalStatus.unknown:
        return 'Your account approval status is unavailable. Please contact the administrator.';
    }
  }

  Future<void> signOut() => _client.auth.signOut();
}
