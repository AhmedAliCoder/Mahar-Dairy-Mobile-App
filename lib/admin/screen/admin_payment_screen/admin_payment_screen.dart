import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/orders/models/payment_model.dart';
import 'package:mahar_dairy_farm/orders/repositories/payment_repository.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class AdminPaymentScreen extends StatefulWidget {
  const AdminPaymentScreen({super.key});

  @override
  State<AdminPaymentScreen> createState() => _AdminPaymentScreenState();
}

class _AdminPaymentScreenState extends State<AdminPaymentScreen> {
  String _filter = 'all';
  late Future<List<PaymentModel>> _payments = _load();

  Future<List<PaymentModel>> _load() =>
      PaymentRepository.instance.getAdminPayments(
        method: _filter == 'cod' ? 'cod' : null,
        status: _filter == 'cod' ? null : _filter,
      );

  void _refresh() => setState(() => _payments = _load());

  Color _statusColor(String status) => switch (status) {
    'paid' || 'cod_collected' => TColors.primaryColor,
    'failed' || 'refunded' => TColors.error,
    'cod_pending' => Colors.deepOrange,
    _ => Colors.blueGrey,
  };

  Future<void> _markCodCollected(PaymentModel payment) async {
    try {
      await PaymentRepository.instance.markCodCollected(payment.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('COD payment marked as collected.')),
      );
      _refresh();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: TColors.error,
        ),
      );
    }
  }

  void _showDetails(PaymentModel payment) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder:
          (context) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Payment details',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const Divider(height: 24),
                  _detail('Transaction ID', payment.transactionId),
                  _detail('Buyer', payment.buyerName),
                  _detail('Seller', payment.sellerName),
                  _detail(
                    'Animal',
                    '${payment.animalType} ${payment.breed}'.trim(),
                  ),
                  _detail(
                    'Amount',
                    'Rs. ${payment.totalAmount.toStringAsFixed(2)}',
                  ),
                  _detail('Method', _method(payment.method)),
                  _detail('Payment status', payment.status.toUpperCase()),
                  _detail(
                    'Transaction date',
                    payment.createdAt == null
                        ? '—'
                        : DateFormat(
                          'dd MMM yyyy, hh:mm a',
                        ).format(payment.createdAt!),
                  ),
                  const SizedBox(height: 12),
                  if (payment.status == 'cod_pending')
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _markCodCollected(payment);
                        },
                        icon: const Icon(Icons.task_alt),
                        label: const Text('Mark COD as collected'),
                      ),
                    ),
                ],
              ),
            ),
          ),
    );
  }

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 125,
          child: Text(label, style: const TextStyle(color: Colors.grey)),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  String _method(String method) => switch (method) {
    'jazzcash_demo' => 'JazzCash Demo',
    'easypaisa_demo' => 'Easypaisa Demo',
    _ => 'Cash on Delivery',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const TAppBar(showBackArrow: true, title: 'Payment Management'),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children:
                  [
                    ('all', 'All'),
                    ('paid', 'Paid'),
                    ('failed', 'Failed'),
                    ('pending', 'Pending'),
                    ('cod', 'COD'),
                  ].map((item) {
                    final selected = _filter == item.$1;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilterChip(
                        label: Text(item.$2),
                        selected: selected,
                        selectedColor: TColors.primaryColor,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : null,
                          fontWeight: selected ? FontWeight.bold : null,
                        ),
                        onSelected: (_) {
                          setState(() {
                            _filter = item.$1;
                            _payments = _load();
                          });
                        },
                      ),
                    );
                  }).toList(),
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<PaymentModel>>(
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
                      Text('Could not load payments: ${snapshot.error}'),
                      TextButton(
                        onPressed: _refresh,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }
              final items = snapshot.data ?? const [];
              if (items.isEmpty) {
                return const Center(child: Text('No payment records found.'));
              }
              return RefreshIndicator(
                onRefresh: () async => _refresh(),
                child: ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final payment = items[index];
                    return Card(
                      child: ListTile(
                        onTap: () => _showDetails(payment),
                        leading: CircleAvatar(
                          backgroundColor: _statusColor(
                            payment.status,
                          ).withOpacity(.12),
                          child: Icon(
                            Icons.receipt_long,
                            color: _statusColor(payment.status),
                          ),
                        ),
                        title: Text(
                          payment.transactionId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${payment.buyerName} → ${payment.sellerName}\n'
                          '${payment.animalType} ${payment.breed} · ${_method(payment.method)}'
                          '${payment.createdAt == null ? '' : '\n${DateFormat('dd MMM yyyy, hh:mm a').format(payment.createdAt!)}'}',
                        ),
                        isThreeLine: true,
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Rs. ${payment.totalAmount.toStringAsFixed(0)}',
                            ),
                            Text(
                              payment.status.toUpperCase(),
                              style: TextStyle(
                                color: _statusColor(payment.status),
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
