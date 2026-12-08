class ProfileModel {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final String? studentId;
  final String? phoneNumber;
  final String? profileImageUrl;
  final String role;

  const ProfileModel({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    this.studentId,
    this.phoneNumber,
    this.profileImageUrl,
    required this.role,
  });

  factory ProfileModel.fromMap(Map<String, dynamic> map) {
    return ProfileModel(
      id: map['id'] as String,
      fullName: map['full_name'] as String? ?? '',
      username: map['username'] as String? ?? '',
      email: map['email'] as String? ?? '',
      studentId: map['student_id'] as String?,
      phoneNumber: map['phone_number'] as String?,
      profileImageUrl: map['profile_image_url'] as String?,
      role: map['role'] as String? ?? 'student',
    );
  }
}
