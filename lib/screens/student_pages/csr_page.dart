import 'package:flutter/material.dart';
import 'package:im_mart_new/widgets/marketplace_listing_page.dart';

class CSRPage extends StatelessWidget {
  const CSRPage({super.key});

  @override
  Widget build(BuildContext context) => const MarketplaceListingPage(
        title: 'CSR',
        marketplaceType: 'CSR',
      );
}
