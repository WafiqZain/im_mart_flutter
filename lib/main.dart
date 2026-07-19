import 'package:flutter/material.dart';
import 'package:im_mart_new/screens/splash_screen.dart';
import 'package:im_mart_new/theme/app_theme.dart';

void main() {
  runApp(const IMCampusMartApp());
}

class IMCampusMartApp extends StatelessWidget {
  const IMCampusMartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'IM Mart',
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}