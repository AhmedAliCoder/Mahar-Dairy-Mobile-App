import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/buyer/screens/buyer_chat_screen/buyer_chat_screen.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class TMessageIcon extends StatelessWidget {
  const TMessageIcon({super.key, required this.iconColor});

  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const BuyerChatScreen()),
        );
      },
      icon: Icon(Icons.message, size: TSizes.iconLg, color: iconColor),
    );
  }
}
