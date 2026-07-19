import 'package:flutter/material.dart';
import 'package:im_mart_new/screens/product_detail_page.dart';
import 'package:im_mart_new/theme/app_theme.dart';

class OthersPage extends StatelessWidget {
  const OthersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> othersProducts = [
      {
        'name': 'Used Casio Calculator',
        'price': 'RM 25',
        'seller': 'Sarah',
        'category': 'Others',
        'description': 'Casio ms-150, battery just replaced, no box, meet-up in college',
        'image': 'assets/images/calculator.jpg',
      },
      {
        'name': 'Printing Service',
        'price': 'RM 0.50/page',
        'seller': 'Daniel',
        'category': 'Others',
        'description': 'black and white RM0.50/page, colour RM1/page. total page more than 20, get discount. pm first',
        'image': 'assets/images/printing.jpg',
      },
      {
        'name': 'Textbooks for Sale',
        'price': 'RM 30',
        'seller': 'Aisyah',
        'category': 'Others',
        'description': 'Computer Science textbooks, good condition',
        'image': 'assets/images/textbooks.jpg',
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Others'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(15),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search products...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          if (othersProducts.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.inbox,
                      size: 80,
                      color: AppTheme.secondarySageGreen.withOpacity(0.3),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No listings in Others yet',
                      style: TextStyle(
                        color: AppTheme.secondarySageGreen.withOpacity(0.7),
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(10),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.75,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: othersProducts.length,
                itemBuilder: (context, index) {
                  final product = othersProducts[index];
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProductDetailPage(
                            product: product,
                          ),
                        ),
                      );
                    },
                    child: Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 120,
                            decoration: BoxDecoration(
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(15),
                                topRight: Radius.circular(15),
                              ),
                              image: product['image'] != null
                                  ? DecorationImage(
                                image: AssetImage(product['image']),
                                fit: BoxFit.cover,
                              )
                                  : null,
                              color: product['image'] == null
                                  ? AppTheme.accentSoftOrange.withOpacity(0.2)
                                  : null,
                            ),
                            child: product['image'] == null
                                ? Center(
                              child: Icon(
                                Icons.image,
                                size: 50,
                                color: AppTheme.accentSoftOrange,
                              ),
                            )
                                : null,
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product['name'],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  product['price'],
                                  style: TextStyle(
                                    color: AppTheme.accentSoftOrange,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'Seller: ${product['seller']}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.secondarySageGreen,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}