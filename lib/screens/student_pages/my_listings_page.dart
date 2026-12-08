import 'package:flutter/material.dart';
import 'package:im_mart_new/models/marketplace_product.dart';
import 'package:im_mart_new/screens/student_pages/edit_listing_page.dart';
import 'package:im_mart_new/screens/student_pages/product_detail_page.dart';
import 'package:im_mart_new/services/product_service.dart';
import 'package:im_mart_new/theme/app_theme.dart';

class MyListingsPage extends StatefulWidget {
  const MyListingsPage({super.key});

  @override
  State<MyListingsPage> createState() => _MyListingsPageState();
}

class _MyListingsPageState extends State<MyListingsPage> {
  final ProductService _service = ProductService();
  List<MarketplaceProduct> _products = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final products = await _service.getMyProducts();
      if (mounted) setState(() => _products = products);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeStatus(MarketplaceProduct product, String status) async {
    try {
      await _service.updateStatus(product.id, status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Listing marked as $status.')),
        );
      }
      await _load();
    } catch (error) {
      if (mounted) _showError('Could not update listing: $error');
    }
  }

  Future<void> _delete(MarketplaceProduct product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete listing?'),
        content: Text('Delete "${product.title}" and its uploaded image?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.deleteProduct(product.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Listing deleted.')),
        );
      }
      await _load();
    } catch (error) {
      if (mounted) _showError('Could not delete listing: $error');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red.shade700),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Listings'),
        backgroundColor: AppTheme.secondarySageGreen,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 120),
                      Center(child: Text('Could not load listings.\n$_error')),
                      TextButton(onPressed: _load, child: const Text('Retry')),
                    ],
                  )
                : _products.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          const SizedBox(height: 140),
                          Icon(Icons.inventory_2_outlined,
                              size: 80,
                              color: AppTheme.secondarySageGreen.withOpacity(0.5)),
                          const SizedBox(height: 20),
                          const Center(child: Text('No listings yet')),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _products.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final product = _products[index];
                          return Card(
                            child: ListTile(
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ProductDetailPage(product: product),
                                  ),
                                );
                              },
                              leading: SizedBox(
                                width: 62,
                                height: 62,
                                child: product.imageUrl?.isNotEmpty == true
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(product.imageUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                const Icon(Icons.image)),
                                      )
                                    : const Icon(Icons.image),
                              ),
                              title: Text(product.title),
                              subtitle: Text(
                                '${product.formattedPrice} • ${product.marketplaceType}\nStatus: ${product.status}',
                              ),
                              isThreeLine: true,
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'Edit') {
                                    Navigator.push<bool>(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => EditListingPage(product: product),
                                      ),
                                    ).then((changed) {
                                      if (changed == true) _load();
                                    });
                                  } else if (value == 'Available' || value == 'Sold') {
                                    _changeStatus(product, value);
                                  } else if (value == 'Delete') {
                                    _delete(product);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'Edit',
                                    child: Text('Edit listing'),
                                  ),
                                  PopupMenuItem(
                                    value: 'Available',
                                    child: Text('Mark available'),
                                  ),
                                  PopupMenuItem(
                                    value: 'Sold',
                                    child: Text('Mark sold'),
                                  ),
                                  PopupMenuDivider(),
                                  PopupMenuItem(
                                    value: 'Delete',
                                    child: Text('Delete listing'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
