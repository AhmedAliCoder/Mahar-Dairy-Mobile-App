import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/orders/models/payment_model.dart';
import 'package:mahar_dairy_farm/orders/repositories/payment_repository.dart';
import 'package:mahar_dairy_farm/orders/screens/demo_payment_screen.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  late Future<List<PaymentModel>> _payments;

  String _methodLabel(String method) {
    switch (method) {
      case 'jazzcash_demo':
        return 'Mobile Wallet (Practice)';
      case 'easypaisa_demo':
        return 'Alternative Mobile Wallet (Practice)';
      case 'cod':
        return 'Cash on Delivery';
      default:
        return method.isEmpty ? 'Payment' : method;
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() => _payments = PaymentRepository.instance.getMyPayments();

  Future<void> _refresh() async {
    setState(_load);
    await _payments;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const TAppBar(showBackArrow: true, title: 'Payment History'),
    body: RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<PaymentModel>>(
        future: _payments,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView(
              children: [
                SizedBox(height: 250),
                Center(child: CircularProgressIndicator()),
              ],
            );
          }
          if (snapshot.hasError) {
            return ListView(
              padding: const EdgeInsets.all(TSizes.defaultSpace),
              children: [
                Text('Could not load payments: ${snapshot.error}'),
                TextButton(onPressed: _refresh, child: const Text('Try again')),
              ],
            );
          }
          final payments = snapshot.data ?? const <PaymentModel>[];
          if (payments.isEmpty) {
            return ListView(
              children: [
                SizedBox(height: 220),
                Center(child: Text('No payment records yet.')),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(TSizes.defaultSpace),
            itemCount: payments.length,
            separatorBuilder:
                (_, __) => const SizedBox(height: TSizes.spaceBtwItems),
            itemBuilder: (context, index) {
              final payment = payments[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.receipt_long),
                  title: Text(
                    '${_methodLabel(payment.method)} ? ${payment.status.toUpperCase()}',
                  ),
                  subtitle: Text(
                    '${payment.orderId.isEmpty ? 'Payment' : 'Order ${payment.orderId}'}'
                    '${payment.amount > 0 ? ' ? PKR ${NumberFormat('#,##0.##').format(payment.amount)}' : ''}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap:
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (_) => DemoPaymentScreen(paymentId: payment.id),
                        ),
                      ),
                ),
              );
            },
          );
        },
      ),
    ),
  );
}
