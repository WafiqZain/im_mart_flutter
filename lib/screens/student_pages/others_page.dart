import 'package:flutter/material.dart';
import 'package:im_mart_new/widgets/marketplace_listing_page.dart';

class OthersPage extends StatelessWidget {
  const OthersPage({super.key});

  @override
  Widget build(BuildContext context) => const MarketplaceListingPage(
        title: 'Others',
        marketplaceType: 'OTHERS',
      );
}
