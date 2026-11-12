import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/orders/models/payment_model.dart';
import 'package:mahar_dairy_farm/orders/repositories/payment_repository.dart';
import 'package:mahar_dairy_farm/orders/screens/demo_payment_screen.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  late Future<List<PaymentModel>> _payments = _load();

  Future<List<PaymentModel>> _load() =>
      PaymentRepository.instance.getMyPayments();

  void _refresh() => setState(() => _payments = _load());

  Future<void> _retry(PaymentModel payment) async {
    try {
      final next = await PaymentRepository.instance.createPayment(
        orderId: payment.orderId,
        method: payment.method,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DemoPaymentScreen(payment: next)),
      );
      _refresh();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: TColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const TAppBar(showBackArrow: true, title: 'Payment History'),
    body: FutureBuilder<List<PaymentModel>>(
      future: _payments,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Could not load payment history: ${snapshot.error}'),
                TextButton(onPressed: _refresh, child: const Text('Try again')),
              ],
            ),
          );
        }
        final payments = snapshot.data ?? const [];
        if (payments.isEmpty) {
          return const Center(child: Text('No payments yet.'));
        }
        return RefreshIndicator(
          onRefresh: () async => _refresh(),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: payments.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final payment = payments[index];
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: TColors.lightGreen,
                    child: Icon(Icons.receipt_long, color: TColors.darkGreen),
                  ),
                  title: Text(
                    '${payment.animalType} ${payment.breed}'.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${payment.transactionId}\n${payment.method.toUpperCase()} · '
                    '${payment.status.toUpperCase()}'
                    '${payment.createdAt == null ? '' : ' · ${DateFormat('dd MMM yyyy, hh:mm a').format(payment.createdAt!)}'}',
                  ),
                  isThreeLine: true,
                  trailing:
                      payment.status == 'failed'
                          ? IconButton(
                            tooltip: 'Retry demo payment',
                            icon: const Icon(
                              Icons.refresh,
                              color: TColors.primaryColor,
                            ),
                            onPressed: () => _retry(payment),
                          )
                          : Text(
                            'Rs. ${payment.totalAmount.toStringAsFixed(0)}',
                          ),
                ),
              );
            },
          ),
        );
      },
    ),
  );
}
