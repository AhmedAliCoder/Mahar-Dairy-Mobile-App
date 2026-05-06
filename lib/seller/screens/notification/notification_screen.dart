import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/appbar.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  final List<Map<String, dynamic>> notifications = const [
    {
      "title": "New Order Received",
      "subtitle": "You got a new order from Ali",
      "time": "2 min ago",
      "isRead": false,
      "icon": Icons.shopping_cart,
    },
    {
      "title": "Message",
      "subtitle": "You have a new message",
      "time": "10 min ago",
      "isRead": true,
      "icon": Icons.message,
    },
    {
      "title": "Payment Successful",
      "subtitle": "Your payment has been received",
      "time": "1 hour ago",
      "isRead": false,
      "icon": Icons.payment,
    },
    {
      "title": "Reminder",
      "subtitle": "Complete your profile",
      "time": "Yesterday",
      "isRead": true,
      "icon": Icons.notifications,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TAppBar(
        showBackArrow: true,
        backgroundColor: TColors.primaryColor,
        title: Text(
          "Notification",
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(color: TColors.white),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: notifications.length,
        itemBuilder: (context, index) {
          final item = notifications[index];

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: item['isRead'] ? Colors.white : Colors.green.shade50,
              borderRadius: BorderRadius.circular(15),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 5,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: Colors.green.shade400,
                  child: Icon(item['icon'], color: TColors.white),
                ),

                const SizedBox(width: 12),

                /// Text Section
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['title'],
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color:
                              item['isRead']
                                  ? Colors.black
                                  : TColors.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item['subtitle'],
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),

                /// Time + unread dot
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(item['time'], style: const TextStyle(fontSize: 12)),
                    const SizedBox(height: 5),
                    if (!item['isRead'])
                      Container(
                        height: 8,
                        width: 8,
                        decoration: const BoxDecoration(
                          color: TColors.primaryColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
