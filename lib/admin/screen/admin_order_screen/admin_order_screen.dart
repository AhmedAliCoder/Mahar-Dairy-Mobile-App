import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/widgets/feature_unavailable_notice.dart';

class AdminOrderScreen extends StatelessWidget {
  const AdminOrderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: const FeatureUnavailableNotice(
        feature: 'Order management is not available yet',
        description:
            'The active API has no order, payment, or payout workflow. No transaction data is being shown.',
      ),
    );
  }
}
