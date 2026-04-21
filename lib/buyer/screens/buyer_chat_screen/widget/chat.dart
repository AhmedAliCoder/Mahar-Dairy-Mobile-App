import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/common/styles/shadow.dart';
import 'package:online_cattle_mandi/common/widgets/appbar/appbar.dart';
import 'package:online_cattle_mandi/common/widgets/icon/notification_icon.dart';
import 'package:online_cattle_mandi/seller/screens/seller_chat_screen/widget/chat_bubble.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';
import 'package:online_cattle_mandi/utils/constants/sizes.dart';
import 'package:online_cattle_mandi/utils/helpers/helper_function.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = THelperFunctions.isDarkMode(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: TAppBar(
        appBarHeight: TSizes.appBarHeight,
        title: Text(
          "Buyer Name",
          style: textTheme.headlineMedium?.copyWith(color: TColors.white),
        ),
        backgroundColor: TColors.primaryColor,
        actions: [
          TNotificationIcon(onPressed: () {}, iconColor: TColors.white),
        ],
      ),
      body: Column(
        children: [
          // --- Message List ---
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(TSizes.defaultSpace),
              itemCount: 5, // Sample count
              itemBuilder: (context, index) {
                bool isMe = index % 2 == 0; // Alternating for demo
                return ChatBubble(
                  message:
                      isMe
                          ? "Sahiwal Cow ki price final kitni hogi?"
                          : "Bhai ye fixed price hai.",
                  isMe: isMe,
                  time: "10:30 PM",
                );
              },
            ),
          ),

          // --- Input Field ---
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: TSizes.md,
              vertical: TSizes.sm,
            ),
            decoration: BoxDecoration(color: TColors.primaryColor),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: "Type a message...",
                      hintStyle: TextStyle(color: Colors.grey),
                      fillColor: dark ? TColors.black : TColors.white,
                      filled: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: TSizes.md,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: TSizes.spaceBtwItems),
                CircleAvatar(
                  backgroundColor: TColors.primaryColor,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: () {},
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
