import 'package:flutter/material.dart';
import 'package:im_mart_new/theme/app_theme.dart';

class SavedItemsPage extends StatelessWidget {
  const SavedItemsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Items'),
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
                Icons.favorite_border,
                size: 80,
                color: AppTheme.accentSoftOrange.withOpacity(0.5),
              ),
              const SizedBox(height: 20),
              Text(
                'No saved items yet',
                style: TextStyle(
                  fontSize: 20,
                  color: AppTheme.secondarySageGreen.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Tap the heart icon on items to save them',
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
