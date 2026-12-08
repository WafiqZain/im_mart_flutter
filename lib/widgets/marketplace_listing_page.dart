import 'package:flutter/material.dart';
import 'package:im_mart_new/controllers/favorite_controller.dart';
import 'package:im_mart_new/models/marketplace_product.dart';
import 'package:im_mart_new/screens/student_pages/product_detail_page.dart';
import 'package:im_mart_new/services/product_service.dart';
import 'package:im_mart_new/theme/app_theme.dart';
import 'package:im_mart_new/widgets/favorite_button.dart';

class MarketplaceListingPage extends StatefulWidget {
  const MarketplaceListingPage({
    super.key,
    required this.title,
    required this.marketplaceType,
  });

  final String title;
  final String marketplaceType;

  @override
  State<MarketplaceListingPage> createState() => _MarketplaceListingPageState();
}

class _MarketplaceListingPageState extends State<MarketplaceListingPage> {
  final ProductService _productService = ProductService();
  final FavoriteController _favoriteController = FavoriteController();
  final TextEditingController _searchController = TextEditingController();

  List<MarketplaceProduct> _products = const [];
  Set<String> _favoriteIds = <String>{};
  final Set<String> _favoriteLoadingIds = <String>{};
  bool _loading = true;
  String? _error;

  // Simple sort value
  String _sortValue = 'newest';

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        _productService.getProductsByMarketplace(widget.marketplaceType),
        _favoriteController.loadIds(),
      ]);
      if (!mounted) return;
      setState(() {
        _products = results[0] as List<MarketplaceProduct>;
        _favoriteIds = results[1] as Set<String>;
      });
    } catch (error, stackTrace) {
      debugPrint('Failed to load ${widget.marketplaceType}: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleFavorite(MarketplaceProduct product) async {
    if (_favoriteLoadingIds.contains(product.id)) return;
    final wasSaved = _favoriteIds.contains(product.id);
    setState(() {
      _favoriteLoadingIds.add(product.id);
      if (wasSaved) {
        _favoriteIds.remove(product.id);
      } else {
        _favoriteIds.add(product.id);
      }
    });

    try {
      await _favoriteController.toggle(
        productId: product.id,
        currentlySaved: wasSaved,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (wasSaved) {
          _favoriteIds.add(product.id);
        } else {
          _favoriteIds.remove(product.id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update saved listing: $error'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _favoriteLoadingIds.remove(product.id));
      }
    }
  }

  // Get filtered products
  List<MarketplaceProduct> get _filteredProducts {
    final query = _searchController.text.trim().toLowerCase();

    // Filter by search
    final filtered = query.isEmpty
        ? _products
        : _products.where((product) {
      return product.title.toLowerCase().contains(query) ||
          product.sellerDisplayName.toLowerCase().contains(query) ||
          (product.categoryName?.toLowerCase().contains(query) ?? false);
    }).toList();

    // Sort
    final sorted = List<MarketplaceProduct>.from(filtered);
    switch (_sortValue) {
      case 'newest':
        sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'oldest':
        sorted.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case 'price_low':
        sorted.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'price_high':
        sorted.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'name_az':
        sorted.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case 'name_za':
        sorted.sort((a, b) => b.title.toLowerCase().compareTo(a.title.toLowerCase()));
        break;
    }
    return sorted;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleProducts = _filteredProducts;
    final query = _searchController.text.trim().toLowerCase();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh listings',
            onPressed: _loading ? null : _loadProducts,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search + Sort Row
          Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                // Search
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search products...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: query.isNotEmpty
                          ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                          });
                        },
                      )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Sort Dropdown
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.grey[300]!,
                      width: 1,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _sortValue,
                      icon: const Icon(
                        Icons.sort,
                        color: AppTheme.secondarySageGreen,
                      ),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.secondarySageGreen,
                      ),
                      onChanged: (String? newValue) {
                        if (newValue != null) {
                          setState(() {
                            _sortValue = newValue;
                          });
                        }
                      },
                      items: const [
                        DropdownMenuItem(value: 'newest', child: Text('Newest')),
                        DropdownMenuItem(value: 'oldest', child: Text('Oldest')),
                        DropdownMenuItem(value: 'price_low', child: Text('Price ↑')),
                        DropdownMenuItem(value: 'price_high', child: Text('Price ↓')),
                        DropdownMenuItem(value: 'name_az', child: Text('A → Z')),
                        DropdownMenuItem(value: 'name_za', child: Text('Z → A')),
                      ],
                      dropdownColor: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Results count
          if (!_loading && visibleProducts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${visibleProducts.length} result${visibleProducts.length != 1 ? 's' : ''}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
              ),
            ),

          if (_error != null)
            MaterialBanner(
              content: Text('Could not load listings.\n$_error'),
              actions: [
                TextButton(onPressed: _loadProducts, child: const Text('Retry')),
              ],
            ),

          if (_loading) const LinearProgressIndicator(minHeight: 2),

          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadProducts,
              child: visibleProducts.isEmpty && !_loading
                  ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.55,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            query.isNotEmpty
                                ? Icons.search_off
                                : Icons.inbox_outlined,
                            size: 80,
                            color: AppTheme.secondarySageGreen
                                .withOpacity(0.35),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            query.isNotEmpty
                                ? 'No matching listings'
                                : 'No listings in ${widget.title} yet',
                            style: TextStyle(
                              fontSize: 16,
                              color: AppTheme.secondarySageGreen
                                  .withOpacity(0.7),
                            ),
                          ),
                          if (query.isNotEmpty)
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _searchController.clear();
                                });
                              },
                              child: const Text('Clear search'),
                            ),
                          if (query.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Text('Be the first to post something!'),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
                  : LayoutBuilder(
                builder: (context, constraints) {
                  final crossAxisCount =
                  constraints.maxWidth >= 700 ? 3 : 2;
                  return GridView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.all(10),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisExtent: 235,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    itemCount: visibleProducts.length,
                    itemBuilder: (context, index) {
                      final product = visibleProducts[index];
                      return _ProductCard(
                        product: product,
                        isFavorite: _favoriteIds.contains(product.id),
                        favoriteLoading:
                        _favoriteLoadingIds.contains(product.id),
                        onFavorite: () => _toggleFavorite(product),
                        onChanged: _loadProducts,
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.isFavorite,
    required this.favoriteLoading,
    required this.onFavorite,
    required this.onChanged,
  });

  final MarketplaceProduct product;
  final bool isFavorite;
  final bool favoriteLoading;
  final VoidCallback onFavorite;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final changed = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (_) => ProductDetailPage(product: product),
            ),
          );
          if (changed == true) await onChanged();
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 125,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _ProductImage(product: product),
                  Positioned(
                    right: 7,
                    top: 7,
                    child: FavoriteButton(
                      isSaved: isFavorite,
                      isLoading: favoriteLoading,
                      onPressed: onFavorite,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      product.formattedPrice,
                      style: const TextStyle(
                        color: AppTheme.accentSoftOrange,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Text(
                          'Seller: ${product.sellerDisplayName}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.secondarySageGreen,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _formatDate(product.createdAt),
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()}w ago';
    } else {
      return '${(difference.inDays / 30).floor()}mo ago';
    }
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.product});
  final MarketplaceProduct product;

  @override
  Widget build(BuildContext context) {
    if (product.imageUrl?.isNotEmpty == true) {
      return Image.network(
        product.imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const _ImagePlaceholder(),
      );
    }
    return const _ImagePlaceholder();
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.accentSoftOrange.withOpacity(0.2),
      child: const Center(
        child: Icon(
          Icons.image_outlined,
          size: 50,
          color: AppTheme.accentSoftOrange,
        ),
      ),
    );
  }
}