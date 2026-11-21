import 'package:flutter/material.dart';
import 'package:mahar_dairy_farm/admin/admin_navigation_menu.dart';
import 'package:mahar_dairy_farm/user/user_navigation_menu.dart';

/// Product roles: Owner/Admin vs User (buyer + seller).
class AppRoles {
  static const admin = 'admin';
  static const user = 'user';
  static const adminAuctionIndex = 3;
  static const userAuctionIndex = 2;

  static String normalize(String? role) {
    final value = (role ?? user).trim().toLowerCase();
    if (value == admin || value == 'owner') return admin;
    return user;
  }

  static bool isAdmin(String? role) => normalize(role) == admin;

  /// Buyer accounts are stored as `user` and shown as User in the app.
  static String label(String? role) => isAdmin(role) ? 'Admin' : 'User';

  static int auctionIndexFor(String? role) =>
      isAdmin(role) ? adminAuctionIndex : userAuctionIndex;

  static Widget homeFor(String? role, {int initialIndex = 0}) {
    return isAdmin(role)
        ? AdminNavigationMenu(initialSelectedIndex: initialIndex)
        : UserNavigationMenu(initialSelectedIndex: initialIndex);
  }

  static Widget auctionHomeFor(String? role) =>
      homeFor(role, initialIndex: auctionIndexFor(role));
}
