import 'package:flutter/material.dart';
import 'package:im_mart_new/models/profile_model.dart';
import 'package:im_mart_new/screens/login_page.dart';
import 'package:im_mart_new/screens/student_pages/my_listings_page.dart';
import 'package:im_mart_new/screens/student_pages/saved_items_page.dart';
import 'package:im_mart_new/screens/student_pages/settings_page.dart';
import 'package:im_mart_new/services/auth_service.dart';
import 'package:im_mart_new/services/profile_service.dart';
import 'package:im_mart_new/theme/app_theme.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ProfileService _profileService = ProfileService();
  ProfileModel? _profile;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await _profileService.getCurrentProfile();
      if (mounted) setState(() => _profile = profile);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile', style: TextStyle(color: Colors.white)),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppTheme.primaryBackground, Colors.white],
            ),
          ),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (_error != null)
                      Card(
                        color: Colors.red.shade50,
                        child: ListTile(
                          title: const Text('Could not load profile'),
                          subtitle: Text(_error!),
                          trailing: TextButton(
                            onPressed: _loadProfile,
                            child: const Text('Retry'),
                          ),
                        ),
                      ),
                    CircleAvatar(
                      radius: 50,
                      backgroundColor:
                          AppTheme.secondarySageGreen.withOpacity(0.2),
                      backgroundImage: _profile?.profileImageUrl?.isNotEmpty == true
                          ? NetworkImage(_profile!.profileImageUrl!)
                          : null,
                      child: _profile?.profileImageUrl?.isNotEmpty == true
                          ? null
                          : const Icon(Icons.person,
                              size: 60, color: AppTheme.secondarySageGreen),
                    ),
                    const SizedBox(height: 15),
                    Center(
                      child: Text(
                        _profile?.fullName.isNotEmpty == true
                            ? _profile!.fullName
                            : 'IM Mart User',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.secondarySageGreen,
                        ),
                      ),
                    ),
                    if (_profile?.username.isNotEmpty == true)
                      Center(child: Text('@${_profile!.username}')),
                    if (_profile?.studentId?.isNotEmpty == true)
                      Center(child: Text('Student ID: ${_profile!.studentId}')),
                    if (_profile?.phoneNumber?.isNotEmpty == true)
                      Center(child: Text(_profile!.phoneNumber!)),
                    const SizedBox(height: 30),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.inventory,
                                color: AppTheme.secondarySageGreen),
                            title: const Text('My Listings'),
                            trailing:
                                const Icon(Icons.arrow_forward_ios, size: 16),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const MyListingsPage(),
                              ),
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: Icon(Icons.favorite,
                                color: AppTheme.accentSoftOrange),
                            title: const Text('Saved Items'),
                            trailing:
                                const Icon(Icons.arrow_forward_ios, size: 16),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SavedItemsPage(),
                              ),
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.settings,
                                color: AppTheme.secondarySageGreen),
                            title: const Text('Settings'),
                            trailing:
                                const Icon(Icons.arrow_forward_ios, size: 16),
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const SettingsPage(),
                                ),
                              );
                              await _loadProfile();
                            },
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: Icon(Icons.logout,
                                color: AppTheme.accentSoftOrange),
                            title: Text('Logout',
                                style: TextStyle(
                                    color: AppTheme.accentSoftOrange)),
                            trailing:
                                const Icon(Icons.arrow_forward_ios, size: 16),
                            onTap: _handleLogout,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await AuthService.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }
}
