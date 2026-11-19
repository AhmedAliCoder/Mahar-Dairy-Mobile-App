import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/notifications/repositories/notification_repository.dart';
import 'package:mahar_dairy_farm/utils/constants/colors.dart';
import 'package:mahar_dairy_farm/utils/constants/sizes.dart';

class TNotificationIcon extends StatefulWidget {
  const TNotificationIcon({
    super.key,
    required this.onPressed,
    required this.iconColor,
  });

  final Future<void> Function() onPressed;
  final Color iconColor;

  @override
  State<TNotificationIcon> createState() => _TNotificationIconState();
}

class _TNotificationIconState extends State<TNotificationIcon> {
  late Future<int> _unreadCount;

  @override
  void initState() {
    super.initState();
    _unreadCount = NotificationRepository.instance.getUnreadCount();
  }

  Future<void> _openNotifications() async {
    await widget.onPressed();
    if (mounted) {
      setState(() {
        _unreadCount = NotificationRepository.instance.getUnreadCount();
      });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: TSizes.md),
    child: FutureBuilder<int>(
      future: _unreadCount,
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        return Stack(
          children: [
            IconButton(
              onPressed: _openNotifications,
              icon: Icon(
                size: TSizes.iconLg,
                Icons.notifications,
                color: widget.iconColor,
              ),
            ),
            if (count > 0)
              Positioned(
                right: 0,
                top: 3,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: TColors.secondaryColor,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Center(
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: Theme.of(context).textTheme.labelLarge!.apply(
                        color: TColors.black,
                        fontSizeFactor: 0.8,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
