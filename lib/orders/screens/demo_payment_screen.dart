import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/orders/models/payment_model.dart';
import 'package:mahar_dairy_farm/orders/repositories/payment_repository.dart';
import 'package:mahar_dairy_farm/user/screens/user_order_screen_widgets/user_order_screen.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class DemoPaymentScreen extends StatefulWidget {
  const DemoPaymentScreen({super.key, required this.payment});

  final PaymentModel payment;

  @override
  State<DemoPaymentScreen> createState() => _DemoPaymentScreenState();
}

class _DemoPaymentScreenState extends State<DemoPaymentScreen> {
  late PaymentModel _payment = widget.payment;
  bool _isProcessing = false;

  String get _methodLabel => switch (_payment.method) {
    'jazzcash_demo' => 'JazzCash Demo',
    'easypaisa_demo' => 'Easypaisa Demo',
    _ => 'Cash on Delivery',
  };

  Future<void> _simulate({required bool success}) async {
    if (_isProcessing || _payment.status != 'pending') return;
    setState(() {
      _isProcessing = true;
    });
    try {
      final result =
          success
              ? await PaymentRepository.instance.simulateSuccess(_payment.id)
              : await PaymentRepository.instance.simulateFailure(_payment.id);
      if (!mounted) return;
      setState(() {
        _payment = result;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: TColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _retry() async {
    setState(() => _isProcessing = true);
    try {
      final next = await PaymentRepository.instance.createPayment(
        orderId: _payment.orderId,
        method: _payment.method,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => DemoPaymentScreen(payment: next)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: TColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final success = _payment.status == 'paid';
    final failed = _payment.status == 'failed';
    final codPending = _payment.status == 'cod_pending';
    return Scaffold(
      appBar: const TAppBar(showBackArrow: true, title: 'Demo Payment'),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _demoBanner(),
                  const SizedBox(height: 20),
                  Icon(
                    success
                        ? Icons.check_circle
                        : failed
                        ? Icons.error
                        : Icons.lock_clock,
                    color:
                        success
                            ? TColors.primaryColor
                            : failed
                            ? TColors.error
                            : TColors.darkGreen,
                    size: 72,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    success
                        ? 'Payment Successful'
                        : failed
                        ? 'Payment Failed'
                        : codPending
                        ? 'Cash on Delivery Confirmed'
                        : 'Confirm Demo Payment',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    success
                        ? 'Your demo order is confirmed. No money was transferred.'
                        : failed
                        ? 'The order remains unpaid. You can safely retry.'
                        : codPending
                        ? 'Pay the seller directly at delivery or inspection. No money was transferred in the app.'
                        : 'Choose a simulation outcome. No provider account or credentials are needed.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Card(
                    color: Theme.of(context).cardColor,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _row('Method', _methodLabel),
                          _row('Demo transaction ID', _payment.transactionId),
                          _row('Order ID', _payment.orderId),
                          _row('Animal price', _money(_payment.amount)),
                          _row('Commission', _money(_payment.commission)),
                          const Divider(),
                          _row(
                            'Total',
                            _money(_payment.totalAmount),
                            emphasize: true,
                          ),
                          _row('Payment status', _payment.status.toUpperCase()),
                        ],
                      ),
                    ),
                  ),
                  if (_isProcessing) ...[
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(),
                    const SizedBox(height: 8),
                    const Text(
                      'Processing demo result…',
                      textAlign: TextAlign.center,
                    ),
                  ] else if (_payment.status == 'pending') ...[
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => _simulate(success: true),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Simulate Successful Payment'),
                      style: FilledButton.styleFrom(
                        backgroundColor: TColors.primaryColor,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _simulate(success: false),
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Simulate Failed Payment'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: TColors.error,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 20),
                    if (failed)
                      FilledButton.icon(
                        onPressed: _isProcessing ? null : _retry,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry Payment'),
                        style: FilledButton.styleFrom(
                          backgroundColor: TColors.primaryColor,
                        ),
                      ),
                    OutlinedButton(
                      onPressed:
                          () => Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => const UserOrderScreen(),
                            ),
                            (route) => route.isFirst,
                          ),
                      child: const Text('View My Orders'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _demoBanner() => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: TColors.lightGreen,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: TColors.primaryColor),
    ),
    child: const Text(
      'DEMO PAYMENT – NO REAL MONEY TRANSFERRED',
      textAlign: TextAlign.center,
      style: TextStyle(color: TColors.darkGreen, fontWeight: FontWeight.bold),
    ),
  );

  Widget _row(String label, String value, {bool emphasize = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: emphasize ? FontWeight.bold : FontWeight.w600,
              color: emphasize ? TColors.darkGreen : null,
            ),
          ),
        ),
      ],
    ),
  );

  String _money(num value) => 'Rs. ${value.toStringAsFixed(2)}';
}
