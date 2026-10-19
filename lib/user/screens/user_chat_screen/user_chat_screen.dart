import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/feature_unavailable_notice.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class UserChatScreen extends StatelessWidget {
  const UserChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TAppBar(
        appBarHeight: TSizes.appBarHeight,
        title: 'Chat',
        backgroundColor: TColors.primaryColor,
      ),
      body: const FeatureUnavailableNotice(
        feature: 'Chat is not available yet',
        description:
            'Messaging is not connected to the active API. No sample conversations are shown.',
      ),
    );
  }
}
