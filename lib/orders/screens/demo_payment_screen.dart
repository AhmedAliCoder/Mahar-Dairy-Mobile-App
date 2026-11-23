import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/orders/models/payment_model.dart';
import 'package:mahar_dairy_farm/orders/repositories/payment_repository.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class DemoPaymentScreen extends StatefulWidget {
  const DemoPaymentScreen({
    super.key,
    this.paymentId,
    this.orderId,
    this.initialPayment,
    this.repository,
  }) : assert(
         (paymentId != null) || (orderId != null) || (initialPayment != null),
         'Provide a payment id, order id, or initial payment.',
       );

  final String? paymentId;
  final String? orderId;
  final PaymentModel? initialPayment;
  final PaymentRepository? repository;

  @override
  State<DemoPaymentScreen> createState() => _DemoPaymentScreenState();
}

class _DemoPaymentScreenState extends State<DemoPaymentScreen> {
  PaymentRepository get _repository =>
      widget.repository ?? PaymentRepository.instance;

  PaymentModel? _payment;
  String _method = 'jazzcash_demo';
  bool _isBusy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _payment = widget.initialPayment;
    if (_payment == null && widget.paymentId != null) _loadPayment();
  }

  Future<void> _loadPayment() async {
    final paymentId = widget.paymentId ?? _payment?.id;
    if (paymentId == null || paymentId.isEmpty) return;
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      final payment = await _repository.getPayment(paymentId);
      if (mounted) setState(() => _payment = payment);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _createOrderPayment() async {
    final orderId = widget.orderId;
    if (orderId == null) return;
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      final payment = await _repository.createForOrder(
        orderId: orderId,
        method: _method,
      );
      if (mounted) setState(() => _payment = payment);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _simulate({required bool success}) async {
    final payment = _payment;
    if (payment == null || payment.id.isEmpty) return;
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      final updated =
          success
              ? await _repository.simulateSuccess(payment.id)
              : await _repository.simulateFailure(payment.id);
      if (mounted) setState(() => _payment = updated);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  String _methodLabel(String method) {
    switch (method) {
      case 'jazzcash_demo':
        return 'JazzCash DEMO';
      case 'easypaisa_demo':
        return 'Easypaisa DEMO';
      case 'cod':
        return 'Cash on Delivery';
      default:
        return method.isEmpty ? 'Not selected' : method;
    }
  }

  bool get _isDemoMethod =>
      _payment?.method == 'jazzcash_demo' ||
      _payment?.method == 'easypaisa_demo';

  bool get _isPending =>
      (_payment?.status.toLowerCase() ?? 'pending') == 'pending';

  @override
  Widget build(BuildContext context) {
    final payment = _payment;
    final isOrderCheckout = widget.orderId != null && payment == null;
    return Scaffold(
      appBar: const TAppBar(showBackArrow: true, title: 'DEMO PAYMENT'),
      body: ListView(
        padding: const EdgeInsets.all(TSizes.defaultSpace),
        children: [
          Container(
            padding: const EdgeInsets.all(TSizes.md),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              border: Border.all(color: Colors.amber.shade800),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DEMO PAYMENT - NO REAL MONEY',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6),
                Text(
                  'This is a simulated payment flow. Never enter card or bank credentials, PINs, or OTPs. No real payment is collected.',
                ),
              ],
            ),
          ),
          const SizedBox(height: TSizes.spaceBtwSection),
          if (isOrderCheckout) ...[
            const Text('Choose a demo payment method'),
            RadioListTile<String>(
              value: 'jazzcash_demo',
              groupValue: _method,
              onChanged:
                  _isBusy ? null : (value) => setState(() => _method = value!),
              title: const Text('JazzCash DEMO'),
            ),
            RadioListTile<String>(
              value: 'easypaisa_demo',
              groupValue: _method,
              onChanged:
                  _isBusy ? null : (value) => setState(() => _method = value!),
              title: const Text('Easypaisa DEMO'),
            ),
            RadioListTile<String>(
              value: 'cod',
              groupValue: _method,
              onChanged:
                  _isBusy ? null : (value) => setState(() => _method = value!),
              title: const Text('Cash on Delivery (COD)'),
            ),
            const SizedBox(height: TSizes.spaceBtwItems),
            ElevatedButton(
              onPressed: _isBusy ? null : _createOrderPayment,
              child: const Text('Continue with DEMO PAYMENT'),
            ),
          ],
          if (payment != null) ...[
            _infoRow('Payment ID', payment.id),
            if (payment.transactionId.isNotEmpty)
              _infoRow('Transaction ID', payment.transactionId),
            if (payment.orderId.isNotEmpty)
              _infoRow('Order ID', payment.orderId),
            _infoRow('Method', _methodLabel(payment.method)),
            _infoRow('Status', payment.status.toUpperCase()),
            if (payment.amount > 0)
              _infoRow(
                'Amount',
                'PKR ${NumberFormat('#,##0.##').format(payment.amount)}',
              ),
            if (payment.failureReason.isNotEmpty)
              _infoRow('Details', payment.failureReason),
            const SizedBox(height: TSizes.spaceBtwItems),
            if (payment.method == 'cod')
              const Text(
                'COD is not an online payment. Pay the seller on delivery or inspection; this app does not collect money.',
              )
            else if (payment.status.toLowerCase() == 'paid') ...[
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(TSizes.md),
                  child: Text(
                    'Payment receipt confirmed. The order is confirmed and the animal is marked sold.',
                  ),
                ),
              ),
              if (payment.transactionId.isNotEmpty)
                _infoRow('Receipt ID', payment.transactionId),
            ] else if (_isDemoMethod && _isPending) ...[
              const Text('Use the demo controls below to simulate a result.'),
              const SizedBox(height: TSizes.spaceBtwItems),
              ElevatedButton.icon(
                onPressed: _isBusy ? null : () => _simulate(success: true),
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Simulate successful DEMO PAYMENT'),
              ),
              OutlinedButton.icon(
                onPressed: _isBusy ? null : () => _simulate(success: false),
                icon: const Icon(Icons.error_outline),
                label: const Text('Simulate failed DEMO PAYMENT'),
              ),
            ] else if (payment.status.toLowerCase() == 'paid' ||
                payment.status.toLowerCase() == 'succeeded' ||
                payment.status.toLowerCase() == 'success')
              const Text('DEMO PAYMENT succeeded. No real money moved.')
            else if (payment.status.toLowerCase() == 'failed')
              const Text('DEMO PAYMENT failed. No real money moved.'),
            TextButton.icon(
              onPressed: _isBusy ? null : _loadPayment,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh payment status'),
            ),
          ],
          if (_isBusy) const Center(child: CircularProgressIndicator()),
          if (_error != null) ...[
            const SizedBox(height: TSizes.spaceBtwItems),
            Text(_error!, style: const TextStyle(color: Colors.red)),
            TextButton(onPressed: _loadPayment, child: const Text('Retry')),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 105, child: Text(label)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
