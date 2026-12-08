import 'package:flutter/material.dart';
import 'package:im_mart_new/screens/student_pages/add_product_page.dart';
import 'package:im_mart_new/screens/student_pages/csr_page.dart';
import 'package:im_mart_new/screens/student_pages/etr_page.dart';
import 'package:im_mart_new/screens/student_pages/others_page.dart';
import 'package:im_mart_new/screens/student_pages/profile_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int currentIndex = 1;
  int _listingRefreshVersion = 0;

  String get _currentMarketplaceType {
    switch (currentIndex) {
      case 0:
        return 'CSR';
      case 1:
        return 'ETR';
      case 2:
      default:
        return 'OTHERS';
    }
  }

  Future<void> _openAddProduct() async {
    final marketplaceType = _currentMarketplaceType;
    final published = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddProductPage(marketplaceType: marketplaceType),
      ),
    );

    if (!mounted || published != true) return;
    setState(() => _listingRefreshVersion++);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Listing published in $marketplaceType.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      CSRPage(key: ValueKey('csr-$_listingRefreshVersion')),
      ETRPage(key: ValueKey('etr-$_listingRefreshVersion')),
      OthersPage(key: ValueKey('others-$_listingRefreshVersion')),
      const ProfilePage(),
    ];

    return Scaffold(
      body: IndexedStack(index: currentIndex, children: pages),
      floatingActionButton: currentIndex == 3
          ? null
          : FloatingActionButton(
              onPressed: _openAddProduct,
              tooltip: 'Add to $_currentMarketplaceType',
              child: const Icon(Icons.add),
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (index) => setState(() => currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.groups), label: 'CSR'),
          BottomNavigationBarItem(icon: Icon(Icons.store), label: 'ETR'),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_bag),
            label: 'Others',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}
