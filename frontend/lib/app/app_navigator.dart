import 'package:flutter/material.dart';

class AppNavigator {
  // ignore: prefer_final_fields
  static GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static bool isHandlingSessionExpiry = false;
}
