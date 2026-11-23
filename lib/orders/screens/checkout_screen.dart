import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/orders/repositories/payment_repository.dart';
import 'package:mahar_dairy_farm/orders/screens/demo_payment_screen.dart';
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

  @override
  void initState() {
    super.initState();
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

  num get _price {
    final fixed = num.tryParse(widget.animal.salePrice) ?? 0;
    return fixed;
  }

  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isPlacingOrder = true);

    try {
      final payment = await PaymentRepository.instance.createForAnimal(
        animalId: widget.animal.id,
        method: _selectedPaymentMethod,
        shippingName: _nameController.text.trim(),
        shippingPhone: _phoneController.text.trim(),
        shippingCity: _cityController.text.trim(),
        shippingAddress: _addressController.text.trim(),
        notes: _notesController.text.trim(),
      );

      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DemoPaymentScreen(initialPayment: payment),
        ),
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
      appBar: const TAppBar(
        showBackArrow: true,
        title: 'Checkout & Place Order',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Animal Card Summary
              Container(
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
                            'Location: ${widget.animal.city.isNotEmpty ? widget.animal.city : "N/A"}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Rs. ${_price.toStringAsFixed(0)}',
                            style: Theme.of(
                              context,
                            ).textTheme.headlineSmall?.copyWith(
                              color: TColors.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: TSizes.spaceBtwSection),
              Text(
                'Shipping & Delivery Details',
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
                'Payment Method',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: TSizes.spaceBtwItems),

              RadioListTile<String>(
                value: 'jazzcash_demo',
                groupValue: _selectedPaymentMethod,
                onChanged:
                    (val) => setState(() => _selectedPaymentMethod = val!),
                title: const Text('Mobile Wallet (Practice)'),
                secondary: const Icon(Icons.account_balance_wallet_outlined),
              ),
              RadioListTile<String>(
                value: 'easypaisa_demo',
                groupValue: _selectedPaymentMethod,
                onChanged:
                    (val) => setState(() => _selectedPaymentMethod = val!),
                title: const Text('Alternative Mobile Wallet (Practice)'),
                secondary: const Icon(Icons.account_balance_wallet_outlined),
              ),
              RadioListTile<String>(
                value: 'cod',
                groupValue: _selectedPaymentMethod,
                onChanged:
                    (val) => setState(() => _selectedPaymentMethod = val!),
                title: const Text('Cash on Delivery (COD) / Pay on Inspection'),
                subtitle: const Text(
                  'Pay the seller directly at delivery or inspection.',
                ),
                secondary: const Icon(
                  Icons.local_shipping,
                  color: TColors.primaryColor,
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(TSizes.md),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
                  border: Border.all(color: Colors.amber.shade800),
                ),
                child: const Text(
                  'PRACTICE PAYMENT ONLY. No real money is transferred. Never enter card or bank credentials, PINs, or OTPs. COD is settled directly with the seller; the app does not collect it.',
                ),
              ),

              const SizedBox(height: TSizes.spaceBtwSection),
              // Price Breakdown
              Container(
                padding: const EdgeInsets.all(TSizes.md),
                decoration: BoxDecoration(
                  color: isDark ? TColors.darkerGrey : TColors.lightContainer,
                  borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Animal Price'),
                        Text('Rs. ${_price.toStringAsFixed(0)}'),
                      ],
                    ),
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
                          'Rs. ${_price.toStringAsFixed(0)}',
                          style: Theme.of(
                            context,
                          ).textTheme.titleLarge?.copyWith(
                            color: TColors.primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: TSizes.spaceBtwSection * 1.5),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isPlacingOrder ? null : _submitOrder,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: TSizes.md),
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
                          : const Text('Confirm & Place Order'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
