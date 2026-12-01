import 'package:flutter/material.dart';
import 'package:thriftio_mobile/shared/widgets/thriftio_app_bar.dart';

class MarketplacePage extends StatelessWidget {
  const MarketplacePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(appBar: ThriftioAppBar(), body: SizedBox.expand());
  }
}
