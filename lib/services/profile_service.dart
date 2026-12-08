import 'package:im_mart_new/models/profile_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<ProfileModel> getCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('No authenticated user.');
    final data = await _client.from('profiles').select().eq('id', user.id).single();
    return ProfileModel.fromMap(data);
  }

  Future<void> updateProfile({required String fullName, required String username, required String phoneNumber}) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('No authenticated user.');
    await _client.from('profiles').update({
      'full_name': fullName.trim(),
      'username': username.trim(),
      'phone_number': phoneNumber.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', user.id);
  }
}
