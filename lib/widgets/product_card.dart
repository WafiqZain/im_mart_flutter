import 'package:flutter/material.dart';
import 'package:im_mart_new/models/product_model.dart';
import 'package:im_mart_new/theme/app_theme.dart';

class ProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final bool isFavorite;
  final VoidCallback? onFavorite;

  const ProductCard({super.key, required this.product, required this.onTap, this.isFavorite = false, this.onFavorite});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  product.thumbnailUrl == null
                      ? Container(color: AppTheme.accentSoftOrange.withOpacity(0.12), child: const Icon(Icons.image_outlined, size: 52))
                      : Image.network(product.thumbnailUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image_outlined, size: 48))),
                  if (onFavorite != null)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Material(
                        color: Colors.white.withOpacity(0.9),
                        shape: const CircleBorder(),
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: onFavorite,
                          icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border, color: AppTheme.accentSoftOrange),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(product.formattedPrice, style: const TextStyle(color: AppTheme.accentSoftOrange, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(product.categoryName, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
