import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/animals/models/animal_model.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/orders/repositories/order_repository.dart';
import 'package:mahar_dairy_farm/user/screens/user_order_screen_widgets/user_order_screen.dart';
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

  String _selectedPaymentMethod = 'cod';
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
    final fixed = num.tryParse(widget.animal.fixedPrice) ?? 0;
    return fixed;
  }

  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isPlacingOrder = true);

    try {
      final order = await OrderRepository.instance.createOrder(
        animalId: widget.animal.id,
        shippingName: _nameController.text.trim(),
        shippingPhone: _phoneController.text.trim(),
        shippingCity: _cityController.text.trim(),
        shippingAddress: _addressController.text.trim(),
        notes: _notesController.text.trim(),
        paymentMethod: _selectedPaymentMethod,
      );

      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder:
            (ctx) => AlertDialog(
              scrollable: true,
              icon: const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 54,
              ),
              title: const Text('Order Placed Successfully!'),
              content: Text(
                'Your order for ${widget.animal.animalType} (${widget.animal.breed}) has been confirmed with Order ID:\n\n${order.id}',
                textAlign: TextAlign.center,
              ),
              actions: [
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => const UserOrderScreen(),
                      ),
                    );
                  },
                  child: const Text('View My Orders'),
                ),
              ],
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
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(TSizes.defaultSpace),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Animal Card Summary
                    Container(
                      padding: const EdgeInsets.all(TSizes.md),
                      decoration: BoxDecoration(
                        color:
                            isDark
                                ? TColors.darkerGrey
                                : TColors.lightContainer,
                        borderRadius: BorderRadius.circular(
                          TSizes.cardRadiusLg,
                        ),
                        border: Border.all(
                          color: TColors.grey.withOpacity(0.3),
                        ),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final compact = constraints.maxWidth < 360;
                          final imageSize = compact ? 64.0 : 80.0;
                          final image = ClipRRect(
                            borderRadius: BorderRadius.circular(
                              TSizes.cardRadiusMd,
                            ),
                            child:
                                widget.animal.mainImage.isNotEmpty
                                    ? Image.network(
                                      widget.animal.mainImage,
                                      width: imageSize,
                                      height: imageSize,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (_, __, ___) => Container(
                                            width: imageSize,
                                            height: imageSize,
                                            color: TColors.grey,
                                            child: const Icon(Icons.pets),
                                          ),
                                    )
                                    : Container(
                                      width: imageSize,
                                      height: imageSize,
                                      color: TColors.grey,
                                      child: const Icon(Icons.pets),
                                    ),
                          );

                          return Row(
                            children: [
                              image,
                              const SizedBox(width: TSizes.spaceBtwItems),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${widget.animal.animalType} - ${widget.animal.breed}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          Theme.of(
                                            context,
                                          ).textTheme.titleLarge,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Location: ${widget.animal.city.isNotEmpty ? widget.animal.city : "N/A"}',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          Theme.of(
                                            context,
                                          ).textTheme.bodyMedium,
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
                          );
                        },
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
                      value: 'cod',
                      groupValue: _selectedPaymentMethod,
                      onChanged:
                          (val) =>
                              setState(() => _selectedPaymentMethod = val!),
                      title: const Text(
                        'Cash on Delivery (COD) / Pay on Inspection',
                      ),
                      subtitle: const Text(
                        'Inspect animal at delivery and pay the driver directly',
                      ),
                      secondary: const Icon(
                        Icons.local_shipping,
                        color: TColors.primaryColor,
                      ),
                    ),

                    const SizedBox(height: TSizes.spaceBtwSection),
                    // Price Breakdown
                    Container(
                      padding: const EdgeInsets.all(TSizes.md),
                      decoration: BoxDecoration(
                        color:
                            isDark
                                ? TColors.darkerGrey
                                : TColors.lightContainer,
                        borderRadius: BorderRadius.circular(
                          TSizes.cardRadiusMd,
                        ),
                      ),
                      child: Column(
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            runSpacing: TSizes.xs,
                            children: [
                              const Text('Animal Price'),
                              Text('Rs. ${_price.toStringAsFixed(0)}'),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            runSpacing: TSizes.xs,
                            children: [
                              Text('Delivery Charges'),
                              Text('Handled with Seller / COD'),
                            ],
                          ),
                          const Divider(height: 20),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            runSpacing: TSizes.xs,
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
                          padding: const EdgeInsets.symmetric(
                            vertical: TSizes.md,
                          ),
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
          ),
        ),
      ),
    );
  }
}
