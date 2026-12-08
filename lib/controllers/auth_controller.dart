import 'package:im_mart_new/core/utils/college_email.dart';
import 'package:im_mart_new/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthController {
  AuthController({AuthRepository? repository})
      : _repository = repository ?? AuthRepository();

  final AuthRepository _repository;

  Future<AuthResponse> register({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
    required String confirmPassword,
  }) {
    if (fullName.trim().isEmpty) {
      throw const FormatException('Please enter your full name.');
    }
    if (!CollegeEmail.isValid(email)) {
      throw const FormatException(
        'Use your @inderamahkota.kpm.edu.my college email.',
      );
    }
    if (phoneNumber.trim().isEmpty) {
      throw const FormatException(
        'Please enter a phone number so buyers can contact you.',
      );
    }
    if (password.length < 6) {
      throw const FormatException(
        'Password must contain at least 6 characters.',
      );
    }
    if (password != confirmPassword) {
      throw const FormatException('Passwords do not match.');
    }
    return _repository.register(
      fullName: fullName,
      email: email,
      phoneNumber: phoneNumber,
      password: password,
    );
  }
}
