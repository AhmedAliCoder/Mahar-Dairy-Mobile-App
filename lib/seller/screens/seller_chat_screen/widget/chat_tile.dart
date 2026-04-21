import 'package:flutter/material.dart';
import 'package:online_cattle_mandi/seller/screens/seller_chat_screen/widget/chat.dart';
import 'package:online_cattle_mandi/utils/constants/colors.dart';

/// Chat Tile
class ChatTile extends StatelessWidget {
  final String name;
  final String message;
  final String time;

  const ChatTile({
    super.key,
    required this.name,
    required this.message,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ChatScreen()),
        );
      },
      child: ListTile(
        leading: const CircleAvatar(backgroundColor: TColors.primaryColor),
        title: Text(name, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(message, style: Theme.of(context).textTheme.labelMedium),
        trailing: Text(time, style: Theme.of(context).textTheme.labelSmall),
      ),
    );
  }
}
