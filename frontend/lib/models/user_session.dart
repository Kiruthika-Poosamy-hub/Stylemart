// ignore_for_file: prefer_final_locals

import 'package:shared_preferences/shared_preferences.dart';

class UserSession {
  static const String tokenKey = 'auth_token';
  static const String userIdKey = 'user_id';
  static const String userNameKey = 'user_name';
  static const String mobileNumberKey = 'mobile_number';
  static const String roleArrayKey = 'user_role_array';

  static Future<void> saveSession({
    required String token,
    required String userId,
    required String userName,
    required String mobileNumber,
    required List<String> roleArray,
  }) async {
    SharedPreferences preferences =
        await SharedPreferences.getInstance();

    await preferences.setString(tokenKey, token);
    await preferences.setString(userIdKey, userId);
    await preferences.setString(userNameKey, userName);
    await preferences.setString(mobileNumberKey, mobileNumber);
    await preferences.setStringList(roleArrayKey, roleArray);
  }

  static Future<String?> getToken() async {
    SharedPreferences preferences =
        await SharedPreferences.getInstance();

    return preferences.getString(tokenKey);
  }

  static Future<String?> getUserId() async {
    SharedPreferences preferences =
        await SharedPreferences.getInstance();

    return preferences.getString(userIdKey);
  }

  static Future<String?> getUserName() async {
    SharedPreferences preferences =
        await SharedPreferences.getInstance();

    return preferences.getString(userNameKey);
  }

  static Future<String?> getMobileNumber() async {
    SharedPreferences preferences =
        await SharedPreferences.getInstance();

    return preferences.getString(mobileNumberKey);
  }

  static Future<List<String>?> getRoleArray() async {
    SharedPreferences preferences =
        await SharedPreferences.getInstance();

    return preferences.getStringList(roleArrayKey);
  }

  static Future<void> clearSession() async {
    SharedPreferences preferences =
        await SharedPreferences.getInstance();

    await preferences.remove(tokenKey);
    await preferences.remove(userIdKey);
    await preferences.remove(userNameKey);
    await preferences.remove(mobileNumberKey);
    await preferences.remove(roleArrayKey);
  }
}