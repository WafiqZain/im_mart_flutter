import 'package:flutter/material.dart';
import 'package:im_mart_new/screens/csr_page.dart';
import 'package:im_mart_new/screens/etr_page.dart';
import 'package:im_mart_new/screens/others_page.dart';
import 'package:im_mart_new/screens/profile_page.dart';
import 'package:im_mart_new/theme/app_theme.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int currentIndex = 1; // Default to ETR (index 1)

  final List<Widget> pages = const [
    CSRPage(),      // Index 0
    ETRPage(),      // Index 1
    OthersPage(),   // Index 2
    ProfilePage(),  // Index 3
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: pages[currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (index) {
          setState(() {
            currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.groups),
            label: 'CSR',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.store),
            label: 'ETR',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_bag),
            label: 'Others',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}