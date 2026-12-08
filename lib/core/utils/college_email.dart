import 'package:im_mart_new/core/constants/supabase_constants.dart';

class CollegeEmail {
  CollegeEmail._();

  static String normalize(String value) => value.trim().toLowerCase();

  static bool isValid(String value) {
    final email = normalize(value);
    if (!email.endsWith(SupabaseConstants.collegeEmailDomain)) return false;
    final localPart = email.substring(
      0,
      email.length - SupabaseConstants.collegeEmailDomain.length,
    );
    return RegExp(r'^[a-z0-9._-]+$').hasMatch(localPart) &&
        localPart.isNotEmpty;
  }

  static String studentIdFrom(String value) {
    final email = normalize(value);
    if (!isValid(email)) {
      throw const FormatException('Invalid KPM Indera Mahkota email.');
    }
    return email.split('@').first;
  }
}
