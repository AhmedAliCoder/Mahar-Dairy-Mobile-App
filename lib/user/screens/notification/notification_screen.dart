import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/common/widgets/appbar/appbar.dart';
import 'package:mahar_dairy_farm/common/widgets/feature_unavailable_notice.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TAppBar(
        showBackArrow: true,
        backgroundColor: TColors.primaryColor,
        title: 'Notifications',
      ),
      body: const FeatureUnavailableNotice(
        feature: 'Notifications are not available yet',
        description:
            'The active API does not persist notifications. No sample alerts are shown.',
      ),
    );
  }
}
