// --- Chat Bubble Widget ---
import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/styles/shadow.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/helpers/helper_function.dart';

class ChatBubble extends StatelessWidget {
  final String message;
  final bool isMe;
  final String time;
  final String senderLabel;
  final String deliveryStatus;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.time,
    this.senderLabel = '',
    this.deliveryStatus = '',
  });

  @override
  Widget build(BuildContext context) {
    final dark = THelperFunctions.isDarkMode(context);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          boxShadow: [TShadowStyle.verticalProductShadow],
          color: isMe ? TColors.primaryColor : TColors.secondaryColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(15),
            topRight: const Radius.circular(15),
            bottomLeft: Radius.circular(isMe ? 15 : 0),
            bottomRight: Radius.circular(isMe ? 0 : 15),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (senderLabel.isNotEmpty) ...[
              Text(
                senderLabel,
                style: TextStyle(
                  color: isMe ? TColors.lightGrey : TColors.darkGrey,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              message,
              style: TextStyle(
                color:
                    isMe ? Colors.white : (dark ? Colors.white : Colors.black),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              time,
              style: TextStyle(
                fontSize: 10,
                color: isMe ? TColors.lightGrey : TColors.darkGrey,
              ),
            ),
            if (deliveryStatus.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                deliveryStatus,
                style: TextStyle(
                  fontSize: 10,
                  fontStyle: FontStyle.italic,
                  color: isMe ? TColors.lightGrey : TColors.darkGrey,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
