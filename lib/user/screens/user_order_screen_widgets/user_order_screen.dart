import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/widgets/feature_unavailable_notice.dart';

class UserOrderScreen extends StatelessWidget {
  const UserOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: const FeatureUnavailableNotice(
        feature: 'Orders are not available yet',
        description:
            'The active API does not support order creation or order tracking. No order data is being shown.',
      ),
    );
  }
}
