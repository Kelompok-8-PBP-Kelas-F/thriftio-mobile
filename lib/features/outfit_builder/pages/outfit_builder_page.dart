import 'package:flutter/material.dart';
import 'package:thriftio_mobile/shared/widgets/thriftio_app_bar.dart';

class OutfitBuilderPage extends StatelessWidget {
  const OutfitBuilderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(appBar: ThriftioAppBar(), body: SizedBox.expand());
  }
}
