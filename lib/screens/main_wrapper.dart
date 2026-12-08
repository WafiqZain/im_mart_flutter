import 'package:flutter/material.dart';
import 'package:im_mart_new/screens/admin/admin_main_page.dart';
import 'package:im_mart_new/screens/student_pages/main_page.dart';
import 'package:im_mart_new/services/auth_service.dart';

class MainWrapper extends StatefulWidget {
  const MainWrapper({super.key});

  @override
  State<MainWrapper> createState() => _MainWrapperState();
}

class _MainWrapperState extends State<MainWrapper> {
  String? userRole;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkUserRole();
  }

  Future<void> _checkUserRole() async {
    try {
      final role = await AuthService.getCurrentUserRole();
      if (!mounted) return;
      setState(() {
        userRole = role;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // Redirect based on role
    if (userRole == 'admin') {
      return const AdminMainPage();
    } else {
      return const MainPage(); // Student main page
    }
  }
}