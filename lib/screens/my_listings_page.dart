import 'package:flutter/material.dart';
import 'package:im_mart_new/theme/app_theme.dart';

class MyListingsPage extends StatelessWidget {
  const MyListingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Listings'),
        backgroundColor: AppTheme.secondarySageGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.primaryBackground, Colors.white],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 80,
                color: AppTheme.secondarySageGreen.withOpacity(0.5),
              ),
              const SizedBox(height: 20),
              Text(
                'No listings yet',
                style: TextStyle(
                  fontSize: 20,
                  color: AppTheme.secondarySageGreen.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Tap the + button to add your first listing',
                style: TextStyle(
                  color: AppTheme.secondarySageGreen.withOpacity(0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
