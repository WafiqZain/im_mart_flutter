import 'package:flutter/material.dart';
import 'package:im_mart_new/screens/add_product_page.dart';
import 'package:im_mart_new/screens/login_page.dart'; // Make sure to import your login page
import 'package:im_mart_new/screens/my_listings_page.dart';
import 'package:im_mart_new/screens/saved_items_page.dart';
import 'package:im_mart_new/screens/settings_page.dart';
import 'package:im_mart_new/theme/app_theme.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Profile', style: TextStyle(color: Colors.white),),
        foregroundColor: AppTheme.secondarySageGreen,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.accentSoftOrange,
        child: const Icon(Icons.add),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddProductPage(),
            ),
          );
        },
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.primaryBackground, Colors.white],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              CircleAvatar(
                radius: 50,
                backgroundColor: AppTheme.secondarySageGreen.withOpacity(0.2),
                child: Icon(
                  Icons.person,
                  size: 60,
                  color: AppTheme.secondarySageGreen,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'Zayn Wafiq',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.secondarySageGreen,
                ),
              ),
              Text(
                'Diploma in Computer Science',
                style: TextStyle(
                  color: AppTheme.secondarySageGreen.withOpacity(0.7),
                ),
              ),Text(
                '01126287500',
                style: TextStyle(
                  color: AppTheme.secondarySageGreen.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 30),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.inventory,
                        color: AppTheme.secondarySageGreen,
                      ),
                      title: const Text('My Listings'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const MyListingsPage(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.favorite,
                        color: AppTheme.accentSoftOrange,
                      ),
                      title: const Text('Saved Items'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SavedItemsPage(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.settings,
                        color: AppTheme.secondarySageGreen,
                      ),
                      title: const Text('Settings'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SettingsPage(),
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.logout,
                        color: AppTheme.accentSoftOrange,
                      ),
                      title: Text(
                        'Logout',
                        style: TextStyle(
                          color: AppTheme.accentSoftOrange,
                        ),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        _handleLogout(context);
                      },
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

  void _handleLogout(BuildContext context) {
    // Show a confirmation dialog before logging out (optional but recommended)
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close the dialog
                _navigateToLogin(context);
              },
              child: Text(
                'Logout',
                style: TextStyle(
                  color: AppTheme.accentSoftOrange,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _navigateToLogin(BuildContext context) {
    // Option 1: Remove all routes and push login page (Recommended)
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) => const LoginPage(), // Replace with your login page widget
      ),
          (Route<dynamic> route) => false, // This removes all previous routes
    );

    // Option 2: Replace the current route with login page
    // Navigator.of(context).pushReplacement(
    //   MaterialPageRoute(
    //     builder: (context) => const LoginPage(),
    //   ),
    // );
  }
}