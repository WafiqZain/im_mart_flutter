import 'package:im_mart_new/models/account_access.dart';
import 'package:im_mart_new/models/profile_model.dart';
import 'package:im_mart_new/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService._();

  static final AuthRepository _repository = AuthRepository();

  static User? get currentUser => _repository.currentUser;
  static bool get isSignedIn => currentUser != null;

  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _repository.signIn(email: email, password: password);
  }

  static Future<bool> hasApprovedStudentSession() {
    return _repository.hasApprovedStudentSession();
  }

  static Future<bool> hasAuthorizedSession() {
    return _repository.hasAuthorizedSession();
  }

  static Future<AccountAccess> getCurrentAccountAccess() {
    return _repository.getCurrentAccountAccess();
  }

  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String username,
    required String studentId,
    String phoneNumber = '',
  }) {
    return _repository.register(
      fullName: fullName,
      email: email,
      phoneNumber: phoneNumber,
      password: password,
    );
  }

  static Future<void> signOut() => _repository.signOut();

  static Future<String?> getCurrentUserRole() async {
    try {
      final access = await _repository.getCurrentAccountAccess();
      return access.role;
    } catch (_) {
      return null;
    }
  }

  static Future<ProfileModel?> getCurrentUserProfile() async {
    try {
      final user = _repository.currentUser;
      if (user == null) return null;

      final response = await Supabase.instance.client
          .from('profiles')
          .select('*')
          .eq('id', user.id)
          .maybeSingle();

      if (response == null) return null;
      return ProfileModel.fromMap(response);
    } catch (_) {
      return null;
    }
  }
}