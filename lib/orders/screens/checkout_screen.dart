import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/orders/models/payment_model.dart';
import 'package:mahar_dairy_farm/orders/repositories/payment_repository.dart';
import 'package:mahar_dairy_farm/orders/screens/demo_payment_screen.dart';
import 'package:mahar_dairy_farm/orders/screens/payment_history_screen.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.animal});

  final AnimalModel animal;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  String _selectedPaymentMethod = 'jazzcash_demo';
  bool _isPlacingOrder = false;
  late Future<PaymentQuote> _quoteFuture;

  @override
  void initState() {
    super.initState();
    _quoteFuture = PaymentRepository.instance.getQuote(widget.animal.id);
    if (widget.animal.city.isNotEmpty) {
      _cityController.text = widget.animal.city;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isPlacingOrder = true);

    try {
      await _quoteFuture;
      final payment = await PaymentRepository.instance.createPayment(
        animalId: widget.animal.id,
        method: _selectedPaymentMethod,
        shippingName: _nameController.text.trim(),
        shippingPhone: _phoneController.text.trim(),
        shippingCity: _cityController.text.trim(),
        shippingAddress: _addressController.text.trim(),
        notes: _notesController.text.trim(),
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DemoPaymentScreen(payment: payment)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isPlacingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = THelperFunctions.isDarkMode(context);

    return Scaffold(
      appBar: TAppBar(
        showBackArrow: true,
        title: 'Secure Demo Checkout',
        actions: [
          IconButton(
            tooltip: 'Payment history',
            onPressed:
                () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const PaymentHistoryScreen(),
                  ),
                ),
            icon: Icon(Icons.receipt_long, color: Colors.white),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: TColors.lightGreen,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: TColors.primaryColor),
                ),
                child: const Text(
                  'DEMO PAYMENT – NO REAL MONEY TRANSFERRED',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: TColors.darkGreen,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: TSizes.spaceBtwItems),
              _buildQuoteSummary(context, isDark),

              const SizedBox(height: TSizes.spaceBtwSection),
              Text(
                'Delivery Details',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: TSizes.spaceBtwItems),

              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Receiver Full Name',
                  prefixIcon: Icon(Icons.person),
                ),
                validator:
                    (val) =>
                        (val == null || val.trim().isEmpty)
                            ? 'Full name is required.'
                            : null,
              ),
              const SizedBox(height: TSizes.spaceBtwItems),

              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Contact Phone Number',
                  prefixIcon: Icon(Icons.phone),
                ),
                validator:
                    (val) =>
                        (val == null || val.trim().isEmpty)
                            ? 'Phone number is required.'
                            : null,
              ),
              const SizedBox(height: TSizes.spaceBtwItems),

              TextFormField(
                controller: _cityController,
                decoration: const InputDecoration(
                  labelText: 'Delivery City',
                  prefixIcon: Icon(Icons.location_city),
                ),
                validator:
                    (val) =>
                        (val == null || val.trim().isEmpty)
                            ? 'City is required.'
                            : null,
              ),
              const SizedBox(height: TSizes.spaceBtwItems),

              TextFormField(
                controller: _addressController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Complete Delivery Address / Farm Location',
                  prefixIcon: Icon(Icons.home),
                ),
                validator:
                    (val) =>
                        (val == null || val.trim().isEmpty)
                            ? 'Delivery address is required.'
                            : null,
              ),
              const SizedBox(height: TSizes.spaceBtwItems),

              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText:
                      'Special Notes / Transportation instructions (Optional)',
                  prefixIcon: Icon(Icons.note),
                ),
              ),

              const SizedBox(height: TSizes.spaceBtwSection),
              Text(
                'Choose Payment Method',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: TSizes.spaceBtwItems),
              _paymentMethodTile(
                method: 'jazzcash_demo',
                title: 'JazzCash Demo',
                subtitle: 'Simulated wallet payment · no account needed',
                icon: Icons.account_balance_wallet_outlined,
                brandColor: const Color(0xffe31837),
              ),
              _paymentMethodTile(
                method: 'easypaisa_demo',
                title: 'Easypaisa Demo',
                subtitle: 'Simulated wallet payment · no account needed',
                icon: Icons.account_balance_wallet,
                brandColor: const Color(0xff55a630),
              ),
              _paymentMethodTile(
                method: 'cod',
                title: 'Cash on Delivery (COD)',
                subtitle: 'Pay the seller at delivery or inspection',
                icon: Icons.local_shipping_outlined,
                brandColor: TColors.darkGreen,
              ),
              const SizedBox(height: TSizes.spaceBtwItems),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(TSizes.md),
                decoration: BoxDecoration(
                  color: isDark ? TColors.darkerGrey : TColors.lightGreen,
                  borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
                ),
                child: const Text(
                  'JazzCash and Easypaisa are shown for demonstration only. '
                  'No real payment service is contacted. Never enter a PIN, OTP, '
                  'password, or banking details.',
                ),
              ),

              const SizedBox(height: TSizes.spaceBtwSection),
              _buildPriceBreakdown(),

              const SizedBox(height: TSizes.spaceBtwSection * 1.5),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isPlacingOrder ? null : _submitOrder,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: TSizes.md),
                    backgroundColor: TColors.primaryColor,
                  ),
                  child:
                      _isPlacingOrder
                          ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                          : Text(
                            _selectedPaymentMethod == 'cod'
                                ? 'Place COD Order'
                                : 'Continue to Demo Payment',
                          ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuoteSummary(
    BuildContext context,
    bool isDark,
  ) => FutureBuilder<PaymentQuote>(
    future: _quoteFuture,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(TSizes.md),
            child: Column(
              children: [
                Text(
                  'Could not load a current server price: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed:
                      () => setState(
                        () =>
                            _quoteFuture = PaymentRepository.instance.getQuote(
                              widget.animal.id,
                            ),
                      ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        );
      }
      final quote = snapshot.data!;
      return Container(
        padding: const EdgeInsets.all(TSizes.md),
        decoration: BoxDecoration(
          color: isDark ? TColors.darkerGrey : TColors.lightContainer,
          borderRadius: BorderRadius.circular(TSizes.cardRadiusLg),
          border: Border.all(color: TColors.grey.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
              child:
                  widget.animal.mainImage.isNotEmpty
                      ? Image.network(
                        widget.animal.mainImage,
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                        errorBuilder:
                            (_, __, ___) => Container(
                              width: 80,
                              height: 80,
                              color: TColors.grey,
                              child: const Icon(Icons.pets),
                            ),
                      )
                      : Container(
                        width: 80,
                        height: 80,
                        color: TColors.grey,
                        child: const Icon(Icons.pets),
                      ),
            ),
            const SizedBox(width: TSizes.spaceBtwItems),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.animal.animalType} - ${widget.animal.breed}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Seller: ${quote.sellerName}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Rs. ${quote.animalPrice.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: TColors.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _paymentMethodTile({
    required String method,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color brandColor,
  }) {
    final selected = _selectedPaymentMethod == method;
    return Card(
      color: selected ? TColors.lightGreen : null,
      child: RadioListTile<String>(
        value: method,
        groupValue: _selectedPaymentMethod,
        onChanged: (value) => setState(() => _selectedPaymentMethod = value!),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        secondary: Icon(icon, color: brandColor),
        activeColor: TColors.primaryColor,
      ),
    );
  }

  Widget _buildPriceBreakdown() => FutureBuilder<PaymentQuote>(
    future: _quoteFuture,
    builder: (context, snapshot) {
      final quote = snapshot.data;
      if (quote == null) {
        return const SizedBox.shrink();
      }
      return Container(
        padding: const EdgeInsets.all(TSizes.md),
        decoration: BoxDecoration(
          color: TColors.lightGreen,
          borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
        ),
        child: Column(
          children: [
            _priceRow('Animal price', quote.animalPrice),
            const SizedBox(height: 8),
            _priceRow('Platform commission', quote.commission),
            const SizedBox(height: 8),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Delivery Charges'),
                Text('Handled with Seller / COD'),
              ],
            ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Payable',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  'Rs. ${quote.totalAmount.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: TColors.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );

  Widget _priceRow(String label, num amount) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [Text(label), Text('Rs. ${amount.toStringAsFixed(2)}')],
  );
}
