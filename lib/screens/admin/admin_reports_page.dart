import 'package:flutter/material.dart';
import 'package:im_mart_new/models/product_report.dart';
import 'package:im_mart_new/services/report_service.dart';
import 'package:im_mart_new/theme/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({super.key});

  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage> {
  final ReportService _reportService = ReportService();

  List<ProductReport> _reports = [];
  Map<String, String> _productTitles = {};
  Map<String, String> _reporterNames = {};
  Map<String, String?> _productImages = {};
  Map<String, String?> _sellerPhones = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final reports = await _reportService.getAllReports();

      final productIds = reports.map((r) => r.productId).toSet().toList();
      final reporterIds = reports.map((r) => r.reporterId).toSet().toList();

      Map<String, String> productTitles = {};
      Map<String, String> reporterNames = {};
      Map<String, String?> productImages = {};
      Map<String, String?> sellerPhones = {};

      if (productIds.isNotEmpty) {
        // Fetch product titles and seller IDs
        final productData = await Supabase.instance.client
            .from('products')
            .select('id, title, seller_id')
            .inFilter('id', productIds);

        productTitles = {
          for (var p in productData)
            p['id'] as String: p['title'] as String
        };

        // Map product IDs to seller IDs
        final sellerIds = productData
            .map((p) => p['seller_id'] as String?)
            .whereType<String>()
            .toSet()
            .toList();

        // Fetch product images
        final imageData = await Supabase.instance.client
            .from('product_images')
            .select('product_id, image_url, sort_order')
            .inFilter('product_id', productIds)
            .order('sort_order', ascending: true);

        // Keep only the first image for each product
        for (var image in imageData) {
          final productId = image['product_id'] as String;
          productImages.putIfAbsent(
            productId,
                () => image['image_url'] as String?,
          );
        }

        // Fetch seller phone numbers
        if (sellerIds.isNotEmpty) {
          final sellerData = await Supabase.instance.client
              .from('profiles')
              .select('id, phone_number')
              .inFilter('id', sellerIds);

          // Store phone numbers using product ID as the key
          final phonesBySellerId = {
            for (var seller in sellerData)
              seller['id'] as String:
              seller['phone_number'] as String?
          };

          for (var product in productData) {
            final productId = product['id'] as String;
            final sellerId = product['seller_id'] as String?;

            productImages.putIfAbsent(productId, () => null);

            sellerPhones[productId] = sellerId == null
                ? null
                : phonesBySellerId[sellerId];
          }
        }
      }

      // Fetch reporter names
      if (reporterIds.isNotEmpty) {
        final reporterData = await Supabase.instance.client
            .from('profiles')
            .select('id, full_name')
            .inFilter('id', reporterIds);

        reporterNames = {
          for (var p in reporterData)
            p['id'] as String:
            (p['full_name'] as String?) ?? 'Unknown'
        };
      }

      if (!mounted) return;

      setState(() {
        _reports = reports;
        _productTitles = productTitles;
        _reporterNames = reporterNames;
        _productImages = productImages;
        _sellerPhones = sellerPhones;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _updateStatus(ProductReport report, String newStatus) async {
    try {
      await _reportService.updateReportStatus(
        reportId: report.id,
        newStatus: newStatus,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Report marked as $newStatus'),
          backgroundColor: Colors.green,
        ),
      );
      await _loadReports();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _contactSeller(String? phoneNumber) async {
    if (phoneNumber == null || phoneNumber.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Seller phone number is unavailable.'),
        ),
      );
      return;
    }

    // Remove spaces, +, dashes and other non-numeric characters.
    String phone = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');

    // Convert Malaysian numbers into international format.
    // Example: 0123456789 -> 60123456789
    if (phone.startsWith('0')) {
      phone = '60${phone.substring(1)}';
    } else if (!phone.startsWith('60')) {
      phone = '60$phone';
    }

    const message =
        'Hello, this is the IM MART admin. We received a report '
        'regarding your listing. We would like to discuss this matter with you.';

    final whatsappUrl = Uri.parse(
      'https://wa.me/$phone?text=${Uri.encodeComponent(message)}',
    );

    try {
      final launched = await launchUrl(
        whatsappUrl,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to open WhatsApp.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to open WhatsApp.'),
        ),
      );
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'reviewed':
        return Colors.blue;
      case 'resolved':
        return Colors.green;
      case 'dismissed':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports'),
        backgroundColor: AppTheme.adminPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadReports,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _buildError()
          : _reports.isEmpty
          ? _buildEmpty()
          : RefreshIndicator(
        onRefresh: _loadReports,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _reports.length,
          itemBuilder: (context, index) =>
              _buildReportCard(_reports[index]),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline,
                size: 60, color: Colors.red.shade400),
            const SizedBox(height: 16),
            Text('Failed to load reports\n$_error',
                textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadReports,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined,
              size: 80,
              color: AppTheme.adminPrimary.withOpacity(0.3)),
          const SizedBox(height: 16),
          const Text(
            'No reports yet',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'Submitted reports will appear here',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCard(ProductReport report) {
    final productTitle = _productTitles[report.productId] ?? 'Unknown listing';
    final reporterName = _reporterNames[report.reporterId] ?? 'Unknown user';
    final statusColor = _statusColor(report.status);
    final isPending = report.status.toLowerCase() == 'pending';
    final isReviewed = report.status.toLowerCase() == 'reviewed';

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row: reason + status chip
            Row(
              children: [
                Expanded(
                  child: Text(
                    report.reason,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.adminPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor.withOpacity(0.4)),
                  ),
                  child: Text(
                    report.status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Product info
            _infoRow(Icons.inventory_2_outlined, 'Listing', productTitle),
            const SizedBox(height: 10),

            // Listing image preview
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                height: 160,
                color: Colors.grey[100],
                child: _productImages[report.productId] != null
                    ? Image.network(
                  _productImages[report.productId]!,
                  width: double.infinity,
                  height: 160,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.broken_image_outlined,
                            size: 35,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Unable to load image',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  },
                )
                    : const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.image_not_supported_outlined,
                        size: 35,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 5),
                      Text(
                        'No listing image available',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Reporter info
            _infoRow(Icons.person_outline, 'Reported by', reporterName),
            const SizedBox(height: 6),

            // Date
            _infoRow(Icons.schedule, 'Submitted', _formatDate(report.createdAt)),

            const SizedBox(height: 12),

// Contact seller via WhatsApp
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _sellerPhones[report.productId] == null
                    ? null
                    : () => _contactSeller(_sellerPhones[report.productId]),
                icon: const Icon(Icons.chat, size: 18),
                label: Text(
                  _sellerPhones[report.productId] == null
                      ? 'Seller Contact Unavailable'
                      : 'Contact Seller via WhatsApp',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey[300],
                  disabledForegroundColor: Colors.grey[600],
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),

            // Optional description
            if (report.description?.isNotEmpty == true) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  report.description!,
                  style: TextStyle(fontSize: 13, color: Colors.grey[800]),
                ),
              ),
            ],

            // Admin notes (if any)
            if (report.adminNotes?.isNotEmpty == true) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.note, size: 16, color: Colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Admin notes: ${report.adminNotes}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Action buttons
            // Action buttons — shown for pending and reviewed reports
            if (isPending || isReviewed) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  // Dismiss button (always shown for pending/reviewed)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _updateStatus(report, 'dismissed'),
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text(
                        'Dismiss',
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.grey[700],
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 6),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Review button (only if still pending)
                  if (isPending) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _updateStatus(report, 'reviewed'),
                        icon: const Icon(Icons.visibility, size: 16),
                        label: const Text(
                          'Review',
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue,
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 6),
                          textStyle: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],

                  // Resolve button (always shown for pending/reviewed)
                  Expanded(
                    flex: isPending ? 1 : 2,
                    child: ElevatedButton.icon(
                      onPressed: () => _updateStatus(report, 'resolved'),
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text(
                        'Resolve',
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 6),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey[600],
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}