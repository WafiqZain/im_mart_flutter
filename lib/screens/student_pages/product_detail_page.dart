import 'package:flutter/material.dart';
import 'package:im_mart_new/models/marketplace_product.dart';
import 'package:im_mart_new/services/favorite_service.dart';
import 'package:im_mart_new/services/report_service.dart';
import 'package:im_mart_new/theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key, required this.product});

  final MarketplaceProduct product;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  final FavoriteService _favoriteService = FavoriteService();
  final ReportService _reportService = ReportService();
  bool _favorite = false;
  bool _favoriteLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.product.isDatabaseProduct) _loadFavorite();
  }

  Future<void> _loadFavorite() async {
    try {
      final value = await _favoriteService.isFavorite(widget.product.id);
      if (mounted) setState(() => _favorite = value);
    } catch (_) {
      // Detail page remains usable when favorites are unavailable.
    }
  }

  Future<void> _toggleFavorite() async {
    if (!widget.product.isDatabaseProduct || _favoriteLoading) return;
    setState(() => _favoriteLoading = true);
    final next = !_favorite;
    try {
      await _favoriteService.setFavorite(widget.product.id, next);
      if (mounted) setState(() => _favorite = next);
    } catch (error) {
      if (mounted) _showMessage('Could not update saved item: $error', true);
    } finally {
      if (mounted) setState(() => _favoriteLoading = false);
    }
  }

  Future<void> _contactSeller() async {
    final phone = widget.product.sellerPhone
        ?.replaceAll(RegExp(r'[^0-9+]'), '')
        .trim();
    if (phone == null || phone.isEmpty) {
      _showMessage('The seller has not added a phone number yet.', true);
      return;
    }
    var international = phone;
    if (international.startsWith('0')) {
      international = '60${international.substring(1)}';
    } else if (international.startsWith('+')) {
      international = international.substring(1);
    }
    final message = Uri.encodeComponent(
      'Hi, I am interested in ${widget.product.title} (${widget.product.formattedPrice}) on IM Mart.',
    );
    final uri = Uri.parse('https://wa.me/$international?text=$message');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _showMessage('Could not open WhatsApp.', true);
    }
  }

  Future<void> _reportProduct() async {
    if (!widget.product.isDatabaseProduct) {
      _showMessage('This listing cannot be reported.', true);
      return;
    }
    final controller = TextEditingController();
    String reason = 'Misleading information';
    final submit = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Report listing'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: reason,
                items: const [
                  'Misleading information',
                  'Prohibited item',
                  'Spam or duplicate',
                  'Suspicious seller',
                  'Other',
                ]
                    .map((value) => DropdownMenuItem(
                          value: value,
                          child: Text(value),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setDialogState(() => reason = value);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Additional details (optional)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
    if (submit != true) {
      controller.dispose();
      return;
    }
    try {
      await _reportService.submitReport(
        productId: widget.product.id,
        reason: reason,
        description: controller.text,
      );
      if (mounted) {
        _showMessage('Report submitted. Thank you for helping keep IM Mart safe.');
      }
    } catch (error) {
      if (!mounted) return;
      final msg = error.toString().replaceFirst('Exception: ', '');
      _showMessage(msg, true);
    } finally {
      controller.dispose();
    }
  }

  void _showMessage(String message, [bool error = false]) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : null,
      ));
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.secondarySageGreen,
        elevation: 0,
        actions: [
          if (product.isDatabaseProduct)
            IconButton(
              onPressed: _favoriteLoading ? null : _toggleFavorite,
              icon: _favoriteLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(_favorite ? Icons.favorite : Icons.favorite_border),
              tooltip: _favorite ? 'Remove from saved' : 'Save item',
            ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'report') _reportProduct();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'report', child: Text('Report listing')),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 250,
              width: double.infinity,
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
                child: _buildProductImage(product),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.title,
                      style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.secondarySageGreen)),
                  const SizedBox(height: 10),
                  Text(product.formattedPrice,
                      style: TextStyle(
                          fontSize: 24,
                          color: AppTheme.accentSoftOrange,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _chip('Seller: ${product.sellerDisplayName}'),
                      _chip(product.marketplaceType),
                      if (product.categoryName != null)
                        _chip(product.categoryName!),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _infoRow(Icons.inventory_2_outlined, 'Quantity',
                      product.quantity.toString()),
                  _infoRow(Icons.verified_outlined, 'Condition',
                      product.condition),
                  _infoRow(Icons.local_shipping_outlined, 'Pickup',
                      product.pickupMethod),
                  if (product.meetingLocation?.isNotEmpty == true)
                    _infoRow(Icons.location_on_outlined, 'Meeting location',
                        product.meetingLocation!),
                  const Divider(height: 36),
                  const Text('Product Description',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.secondarySageGreen)),
                  const SizedBox(height: 10),
                  Text(product.description,
                      style: const TextStyle(fontSize: 16, height: 1.5)),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _contactSeller,
                      icon: const Icon(Icons.chat),
                      label: const Text('Contact Seller on WhatsApp'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.secondarySageGreen,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.secondarySageGreen.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text,
            style: const TextStyle(color: AppTheme.secondarySageGreen)),
      );

  Widget _infoRow(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppTheme.secondarySageGreen),
            const SizedBox(width: 10),
            Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w600)),
            Expanded(child: Text(value)),
          ],
        ),
      );

  Widget _buildProductImage(MarketplaceProduct product) {
    if (product.imageUrl?.isNotEmpty == true) {
      return Image.network(product.imageUrl!, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _imagePlaceholder());
    }
    return _imagePlaceholder();
  }

  Widget _imagePlaceholder() => ColoredBox(
        color: AppTheme.accentSoftOrange.withOpacity(0.2),
        child: Center(
          child: Icon(Icons.image,
              size: 100, color: AppTheme.accentSoftOrange),
        ),
      );
}
