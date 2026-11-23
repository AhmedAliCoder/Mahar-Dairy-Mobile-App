import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/orders/models/payment_model.dart';
import 'package:mahar_dairy_farm/orders/repositories/order_repository.dart';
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
  final String _method = 'jazzcash_demo';
  bool _isBusy = false;
  bool _allowPop = false;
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

  Future<void> _confirmDemoPayment() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      var payment = _payment;
      if (payment == null) {
        final paymentId = widget.paymentId;
        if (paymentId != null && paymentId.isNotEmpty) {
          payment = await _repository.getPayment(paymentId);
          if (mounted) setState(() => _payment = payment);
        } else {
          final orderId = widget.orderId;
          if (orderId == null || orderId.isEmpty) {
            throw StateError('The order could not be identified.');
          }
          payment = await _repository.createForOrder(
            orderId: orderId,
            method: _method,
          );
          if (mounted) setState(() => _payment = payment);
        }
      }
      if (payment.status.toLowerCase() == 'paid' ||
          payment.status.toLowerCase() == 'failed') {
        if (mounted) setState(() => _payment = payment);
        return;
      }
      if (payment.method == 'cod') {
        throw StateError(
          'Cash on Delivery is paid offline, not in practice checkout.',
        );
      }
      if (payment.status.toLowerCase() != 'pending') {
        throw StateError('This payment is no longer pending.');
      }
      final updated = await _repository.simulateSuccess(payment.id);
      if (mounted) setState(() => _payment = updated);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handleBack() async {
    if (_isBusy) return;
    var payment = _payment;
    if (payment == null && widget.paymentId != null) {
      setState(() {
        _isBusy = true;
        _error = null;
      });
      try {
        payment = await _repository.getPayment(widget.paymentId!);
        if (mounted) setState(() => _payment = payment);
      } catch (error) {
        if (mounted) {
          setState(() {
            _isBusy = false;
            _error = 'Could not verify the pending payment: $error';
          });
        }
        return;
      }
      if (!mounted) return;
      setState(() => _isBusy = false);
    }
    if (payment?.status.toLowerCase() == 'paid') {
      _popAfterBack();
      return;
    }

    final orderId = payment?.orderId ?? widget.orderId;
    if (orderId == null ||
        orderId.isEmpty ||
        payment?.status.toLowerCase() == 'failed') {
      _popAfterBack();
      return;
    }

    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await OrderRepository.instance.cancelOrder(orderId);
      if (mounted) _popAfterBack();
    } catch (error) {
      if (mounted) {
        setState(() {
          _isBusy = false;
          _error = 'Could not cancel the pending order: $error';
        });
      }
    }
  }

  void _popAfterBack() {
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  String _methodLabel(String method) {
    switch (method) {
      case 'jazzcash_demo':
        return 'Mobile Wallet (Practice)';
      case 'easypaisa_demo':
        return 'Alternative Mobile Wallet (Practice)';
      case 'cod':
        return 'Cash on Delivery';
      default:
        return method.isEmpty ? 'Not selected' : method;
    }
  }

  bool get _isDemoMethod =>
      _payment?.method == 'jazzcash_demo' ||
      _payment?.method == 'easypaisa_demo';

  bool get _canConfirmPayment {
    final payment = _payment;
    if (payment == null) {
      return widget.orderId != null || widget.paymentId != null;
    }
    return payment.status.toLowerCase() == 'pending' &&
        payment.method != 'cod' &&
        _isDemoMethod;
  }

  @override
  Widget build(BuildContext context) {
    final payment = _payment;
    return PopScope<void>(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: TAppBar(
          title: 'Payment',
          leadingIcon: Icons.arrow_back,
          leadingOnPressed: _handleBack,
        ),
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
                    'PRACTICE PAYMENT - NO REAL MONEY',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'This is a practice payment flow. Never enter card or bank credentials, PINs, or OTPs. No real money is transferred.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: TSizes.spaceBtwSection),
            if (widget.orderId != null && payment == null)
              const Text('Your order is pending. Confirm to complete payment.'),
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
                      'Payment Successful. The order is paid and the animal is marked sold. No real money was transferred.',
                    ),
                  ),
                ),
                if (payment.transactionId.isNotEmpty)
                  _infoRow('Receipt ID', payment.transactionId),
              ] else if (payment.status.toLowerCase() == 'failed')
                const Text(
                  'Payment Failed. The order was cancelled and the listing was released. No real money was transferred.',
                )
              else if (payment.status.toLowerCase() == 'pending' &&
                  _isDemoMethod)
                const Text(
                  'Confirm to complete payment. No real money will be transferred.',
                ),
            ],
            if (_isBusy && payment == null)
              const Padding(
                padding: EdgeInsets.all(TSizes.spaceBtwItems),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (_canConfirmPayment) ...[
              const SizedBox(height: TSizes.spaceBtwItems),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isBusy ? null : _confirmDemoPayment,
                  icon:
                      _isBusy
                          ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : const Icon(Icons.check_circle_outline),
                  label: const Text('Confirm Payment'),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: TSizes.spaceBtwItems),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
          ],
        ),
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
