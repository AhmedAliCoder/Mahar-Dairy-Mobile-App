import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/animals/cattle_detail_screen.dart';
import 'package:mahar_dairy_farm/animals/purchase_offer_screen.dart';
import 'package:mahar_dairy_farm/animals/repositpries/animal_repository.dart';
import 'package:mahar_dairy_farm/notifications/models/notification_model.dart';
import 'package:mahar_dairy_farm/notifications/repositories/notification_repository.dart';
import 'package:mahar_dairy_farm/orders/screens/demo_payment_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_order_screen_widgets/user_order_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/chat_detail_screen.dart';
import 'package:mahar_dairy_farm/user/screens/user_chat_screen/repositories/chat_repository.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  late Future<List<NotificationModel>> _notificationsFuture;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  void _loadNotifications() {
    setState(() {
      _notificationsFuture = NotificationRepository.instance.getNotifications();
    });
  }

  Future<void> _markAllAsRead() async {
    try {
      await NotificationRepository.instance.markAllAsRead();
      _loadNotifications();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All notifications marked as read.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _openNotification(NotificationModel item) async {
    try {
      if (!item.isRead) {
        await NotificationRepository.instance.markAsRead(item.id);
        _loadNotifications();
      }

      if (!mounted) return;
      if (item.relatedEntityType == 'purchase_offer') {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PurchaseOfferScreen(offerId: item.relatedEntityId),
          ),
        );
      } else if (item.relatedEntityType == 'conversation') {
        final conversations = await ChatRepository.instance.getConversations();
        final matchingConversations = conversations.where(
          (entry) => entry.id == item.relatedEntityId,
        );
        if (matchingConversations.isEmpty) {
          throw Exception('This conversation is no longer available.');
        }
        final conversation = matchingConversations.first;
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatDetailScreen(conversation: conversation),
          ),
        );
      } else if (item.relatedEntityType == 'order') {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder:
                (_) => UserOrderScreen(initialOrderId: item.relatedEntityId),
          ),
        );
      } else if (item.relatedEntityType == 'payment') {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DemoPaymentScreen(paymentId: item.relatedEntityId),
          ),
        );
      } else if (item.relatedEntityType == 'animal') {
        final animal = await AnimalRepository.instance.getAnimal(
          item.relatedEntityId,
        );
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CattleDetailScreen(animal: animal)),
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _delete(NotificationModel item) async {
    try {
      await NotificationRepository.instance.deleteNotification(item.id);
      _loadNotifications();
    } catch (_) {}
  }

  IconData _iconForType(String type) {
    switch (type.toLowerCase()) {
      case 'order':
        return Icons.local_shipping;
      case 'payment':
        return Icons.receipt_long;
      case 'chat':
        return Icons.chat_bubble;
      case 'purchase_offer':
      case 'purchase_offer_accepted':
      case 'purchase_offer_rejected':
      case 'purchase_completed':
        return Icons.shopping_bag_outlined;
      case 'auction':
      case 'bid':
        return Icons.gavel;
      default:
        return Icons.notifications;
    }
  }

  Color _colorForType(String type) {
    switch (type.toLowerCase()) {
      case 'order':
        return Colors.blue;
      case 'chat':
        return Colors.green;
      case 'auction':
      case 'bid':
        return Colors.amber.shade800;
      default:
        return TColors.primaryColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = THelperFunctions.isDarkMode(context);

    return Scaffold(
      appBar: TAppBar(
        showBackArrow: true,
        title: 'Notifications',
        actions: [
          IconButton(
            tooltip: 'Mark all as read',
            icon: const Icon(Icons.done_all, color: Colors.white),
            onPressed: _markAllAsRead,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadNotifications(),
        child: FutureBuilder<List<NotificationModel>>(
          future: _notificationsFuture,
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
                        'Could not load notifications: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: TSizes.spaceBtwItems),
                      ElevatedButton(
                        onPressed: _loadNotifications,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final list = snapshot.data ?? [];

            if (list.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(TSizes.defaultSpace),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.notifications_off_outlined,
                        size: 72,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: TSizes.spaceBtwItems),
                      Text(
                        'No notifications yet',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: TSizes.sm),
                      Text(
                        'You will receive updates about bids, orders, and chats here.',
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(TSizes.defaultSpace),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = list[index];
                final color = _colorForType(item.type);

                return Dismissible(
                  key: Key(item.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    color: Colors.red,
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) => _delete(item),
                  child: InkWell(
                    onTap: () => _openNotification(item),
                    borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
                    child: Container(
                      padding: const EdgeInsets.all(TSizes.md),
                      decoration: BoxDecoration(
                        color:
                            item.isRead
                                ? (isDark ? TColors.darkerGrey : Colors.white)
                                : (isDark
                                    ? Colors.grey.shade900
                                    : TColors.primaryColor.withOpacity(0.06)),
                        borderRadius: BorderRadius.circular(
                          TSizes.cardRadiusMd,
                        ),
                        border: Border.all(
                          color:
                              item.isRead
                                  ? (isDark
                                      ? Colors.grey.shade800
                                      : Colors.grey.shade200)
                                  : TColors.primaryColor.withOpacity(0.3),
                          width: item.isRead ? 1 : 1.5,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _iconForType(item.type),
                              color: color,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: TSizes.spaceBtwItems),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: TextStyle(
                                          fontWeight:
                                              item.isRead
                                                  ? FontWeight.w600
                                                  : FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    if (!item.isRead)
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                          color: TColors.primaryColor,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                                if (item.body.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    item.body,
                                    style: TextStyle(
                                      color:
                                          isDark
                                              ? Colors.grey.shade300
                                              : Colors.grey.shade700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                                if (item.createdAt != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    DateFormat(
                                      'dd MMM, hh:mm a',
                                    ).format(item.createdAt!),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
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
}
