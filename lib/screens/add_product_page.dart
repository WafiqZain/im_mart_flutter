import 'package:flutter/material.dart';
import 'package:im_mart_new/theme/app_theme.dart';

class AddProductPage extends StatelessWidget {
  const AddProductPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Register Sale'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add New Listing',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.secondarySageGreen,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: AppTheme.secondarySageGreen.withOpacity(0.3),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_photo_alternate,
                    size: 50,
                    color: AppTheme.secondarySageGreen.withOpacity(0.5),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap to upload image',
                    style: TextStyle(
                      color: AppTheme.secondarySageGreen.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Product Name',
                prefixIcon: Icon(Icons.shopping_bag),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Description',
                prefixIcon: Icon(Icons.description),
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Price',
                prefixIcon: Icon(Icons.price_change),
              ),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              value: null,
              hint: const Text('Select Category'),
              items: const [
                DropdownMenuItem(
                  value: 'CSR',
                  child: Text('CSR'),
                ),
                DropdownMenuItem(
                  value: 'ETR',
                  child: Text('ETR'),
                ),
                DropdownMenuItem(
                  value: 'Others',
                  child: Text('Others'),
                ),
              ],
              onChanged: (value) {},
              decoration: const InputDecoration(
                labelText: 'Category',
                prefixIcon: Icon(Icons.category),
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('Publish Listing'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}