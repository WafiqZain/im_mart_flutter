import 'package:flutter/material.dart';
import 'package:im_mart_new/widgets/marketplace_listing_page.dart';

class ETRPage extends StatelessWidget {
  const ETRPage({super.key});

  @override
  Widget build(BuildContext context) => const MarketplaceListingPage(
        title: 'ETR',
        marketplaceType: 'ETR',
      );
}
