import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/orders/models/order_model.dart';
import 'package:mahar_dairy_farm/orders/repositories/order_repository.dart';
import 'package:mahar_dairy_farm/orders/screens/demo_payment_screen.dart';
import 'package:mahar_dairy_farm/orders/screens/payment_history_screen.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef UserOrderLoader = Future<List<OrderModel>> Function({String? status});

class UserOrderScreen extends StatefulWidget {
  const UserOrderScreen({
    super.key,
    this.initialOrderId,
    this.loadOrders,
    this.currentUserId,
  });

  final String? initialOrderId;
  final UserOrderLoader? loadOrders;
  final String? currentUserId;

  @override
  State<UserOrderScreen> createState() => _UserOrderScreenState();
}

class _UserOrderScreenState extends State<UserOrderScreen> {
  String _selectedFilter = 'all';
  late Future<List<OrderModel>> _ordersFuture;
  String? _currentUserId;

  final List<String> _filters = [
    'all',
    'wins',
    'pending',
    'paid',
    'shipped',
    'completed',
    'cancelled',
  ];

  @override
  void initState() {
    super.initState();
    _currentUserId = widget.currentUserId;
    _ordersFuture = _fetchOrders();
    if (_currentUserId == null) _loadCurrentUserId();
    final orderId = widget.initialOrderId;
    if (orderId != null && orderId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          final order = await OrderRepository.instance.getOrder(orderId);
          if (mounted) _showOrderDetails(order);
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(error.toString())));
          }
        }
      });
    }
  }

  Future<List<OrderModel>> _fetchOrders() {
    final status =
        _selectedFilter == 'all' || _selectedFilter == 'wins'
            ? null
            : _selectedFilter;
    final loader = widget.loadOrders;
    return loader != null
        ? loader(status: status)
        : OrderRepository.instance.getOrders(status: status);
  }

  void _loadOrders() {
    setState(() {
      _ordersFuture = _fetchOrders();
    });
  }

  Future<void> _loadCurrentUserId() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted || widget.currentUserId != null) return;
    setState(() {
      _currentUserId = preferences.getString('userId');
    });
  }

  bool _isBuyer(OrderModel order) =>
      _currentUserId != null && order.buyerId == _currentUserId;

  String _statusLabel(OrderModel order) {
    if (order.status == 'pending') {
      if (order.paymentStatus == 'failed') return 'Payment Failed';
      if (order.paymentStatus == 'expired') return 'Payment Expired';
      return order.saleType == 'auction'
          ? 'Awaiting Winner Payment'
          : 'Awaiting Payment';
    }
    if (order.status == 'paid') return 'Confirmed';
    return order.status.toUpperCase();
  }

  Future<void> _payNow(OrderModel order) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => DemoPaymentScreen(orderId: order.id)),
    );
    if (mounted) _loadOrders();
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'paid':
        return Colors.indigo;
      case 'shipped':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      case 'cancelled':
      case 'returned':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _orderStatusColor(OrderModel order) {
    if (order.status == 'pending' &&
        ['failed', 'expired'].contains(order.paymentStatus)) {
      return Colors.red;
    }
    if (order.status == 'paid') return Colors.green;
    return _getStatusColor(order.status);
  }

  void _showOrderDetails(OrderModel order) {
    final statusLabel = _statusLabel(order);
    final statusColor = _orderStatusColor(order);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: TSizes.defaultSpace,
            right: TSizes.defaultSpace,
            top: TSizes.defaultSpace,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + TSizes.defaultSpace,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: TSizes.spaceBtwItems),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order Details',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              _detailRow('Order ID', order.id),
              _detailRow('Animal', '${order.animalType} - ${order.breed}'),
              _detailRow(
                'Total Price',
                'Rs. ${order.amount.toStringAsFixed(0)}',
              ),
              _detailRow('Payment Method', order.paymentMethod.toUpperCase()),
              _detailRow('Receiver Name', order.shippingName),
              _detailRow('Contact Phone', order.shippingPhone),
              _detailRow('Delivery City', order.shippingCity),
              _detailRow('Address', order.shippingAddress),
              if (order.notes.isNotEmpty) _detailRow('Notes', order.notes),
              if (order.createdAt != null)
                _detailRow(
                  'Placed On',
                  DateFormat('dd MMM yyyy, hh:mm a').format(order.createdAt!),
                ),
              if (order.status == 'pending' && _isBuyer(order)) ...[
                const SizedBox(height: TSizes.spaceBtwItems),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _payNow(order);
                    },
                    icon: const Icon(Icons.payment),
                    label: const Text('Pay Now'),
                  ),
                ),
              ],
              const SizedBox(height: TSizes.spaceBtwSection),
            ],
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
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
  }

  @override
  Widget build(BuildContext context) {
    final isDark = THelperFunctions.isDarkMode(context);
    final filterLabels = {'wins': 'My Winning Auctions'};

    return Scaffold(
      appBar: TAppBar(
        showBackArrow: false,
        title: 'My Orders',
        actions: [
          IconButton(
            tooltip: 'Payment history',
            onPressed:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PaymentHistoryScreen(),
                  ),
                ),
            icon: const Icon(Icons.receipt_long, color: Colors.white),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: TSizes.defaultSpace,
              vertical: TSizes.sm,
            ),
            child: Row(
              children:
                  _filters.map((filter) {
                    final isSelected = _selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(
                          filterLabels[filter] ??
                              filter[0].toUpperCase() + filter.substring(1),
                          style: TextStyle(
                            color:
                                isSelected
                                    ? Colors.white
                                    : (isDark ? Colors.white : Colors.black),
                            fontWeight:
                                isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: TColors.primaryColor,
                        backgroundColor:
                            isDark
                                ? TColors.darkerGrey
                                : TColors.lightContainer,
                        onSelected: (val) {
                          if (val) {
                            setState(() => _selectedFilter = filter);
                            _loadOrders();
                          }
                        },
                      ),
                    );
                  }).toList(),
            ),
          ),

          // Orders List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => _loadOrders(),
              child: FutureBuilder<List<OrderModel>>(
                future: _ordersFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(TSizes.defaultSpace),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 48,
                              color: Colors.red,
                            ),
                            const SizedBox(height: TSizes.spaceBtwItems),
                            Text(
                              'Failed to load orders: ${snapshot.error}',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: TSizes.spaceBtwItems),
                            ElevatedButton(
                              onPressed: _loadOrders,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final allOrders = snapshot.data ?? [];
                  final orders =
                      _selectedFilter == 'wins'
                          ? allOrders
                              .where(
                                (order) =>
                                    order.saleType == 'auction' &&
                                    _isBuyer(order),
                              )
                              .toList()
                          : allOrders;

                  if (orders.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(TSizes.defaultSpace),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.local_shipping_outlined,
                              size: 72,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: TSizes.spaceBtwItems),
                            Text(
                              _selectedFilter == 'wins'
                                  ? 'No winning auctions found'
                                  : 'No ${_selectedFilter == "all" ? "" : _selectedFilter} orders found',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: TSizes.sm),
                            Text(
                              'Purchased animals and auction wins will appear here.',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: Colors.grey),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(TSizes.defaultSpace),
                    itemCount: orders.length,
                    separatorBuilder:
                        (_, __) => const SizedBox(height: TSizes.spaceBtwItems),
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      final statusLabel = _statusLabel(order);
                      final statusColor = _orderStatusColor(order);

                      return InkWell(
                        onTap: () => _showOrderDetails(order),
                        borderRadius: BorderRadius.circular(
                          TSizes.cardRadiusLg,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(TSizes.md),
                          decoration: BoxDecoration(
                            color: isDark ? TColors.darkerGrey : Colors.white,
                            borderRadius: BorderRadius.circular(
                              TSizes.cardRadiusLg,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                            border: Border.all(
                              color:
                                  isDark
                                      ? Colors.grey.shade800
                                      : Colors.grey.shade200,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      TSizes.cardRadiusMd,
                                    ),
                                    child:
                                        order.mainImage.isNotEmpty
                                            ? Image.network(
                                              order.mainImage,
                                              width: 60,
                                              height: 60,
                                              fit: BoxFit.cover,
                                              errorBuilder:
                                                  (_, __, ___) => Container(
                                                    width: 60,
                                                    height: 60,
                                                    color: Colors.grey.shade200,
                                                    child: const Icon(
                                                      Icons.pets,
                                                    ),
                                                  ),
                                            )
                                            : Container(
                                              width: 60,
                                              height: 60,
                                              color: Colors.grey.shade200,
                                              child: const Icon(Icons.pets),
                                            ),
                                  ),
                                  const SizedBox(width: TSizes.spaceBtwItems),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${order.animalType} - ${order.breed}',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Rs. ${order.amount.toStringAsFixed(0)}',
                                          style: TextStyle(
                                            color: TColors.primaryColor,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        if (order.createdAt != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            DateFormat(
                                              'dd MMM yyyy',
                                            ).format(order.createdAt!),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusColor.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      statusLabel,
                                      style: TextStyle(
                                        color: statusColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 20),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Delivery to: ${order.shippingCity}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const Row(
                                    children: [
                                      Text(
                                        'View Details',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: TColors.primaryColor,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right,
                                        size: 16,
                                        color: TColors.primaryColor,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (order.status == 'pending' &&
                                  _isBuyer(order)) ...[
                                const SizedBox(height: TSizes.spaceBtwItems),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () => _payNow(order),
                                    icon: const Icon(Icons.payment),
                                    label: const Text('Pay Now'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
