import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../app/app_navigator.dart';
import '../config/api_config.dart';
import '../models/user_session.dart';
import 'socket_service.dart';
import '../screens/login_screen.dart';

class ApiClient {
  // ignore: prefer_final_fields
  static Dio _dio = _createDio();

  static Dio get dio {
    return _dio;
  }

  static Dio _createDio() {
    return Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        headers: <String, String>{'Content-Type': 'application/json'},
        validateStatus: (int? statusCode) {
          return statusCode != null && statusCode >= 100 && statusCode < 600;
        },
      ),
    );
  }

  static bool removeEveryRoute(Route<dynamic> route) {
    return false;
  }

  static Future<void> handleSessionExpiry() async {
    if (AppNavigator.isHandlingSessionExpiry) {
      return;
    }

    AppNavigator.isHandlingSessionExpiry = true;

    SocketService.disconnect();

    await UserSession.clearSession();

    NavigatorState? navigatorState = AppNavigator.navigatorKey.currentState;

    if (navigatorState == null) {
      AppNavigator.isHandlingSessionExpiry = false;
      return;
    }

    navigatorState.pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const LoginScreen();
        },
      ),
      removeEveryRoute,
    );
  }

  static Future<Map<String, dynamic>> post({
    required String endpoint,
    required Map<String, dynamic> body,
    bool requiresAuthentication = false,
    String? token,
  }) async {
    String? authToken = token;

    if (requiresAuthentication && (authToken == null || authToken.isEmpty)) {
      authToken = await UserSession.getToken();
    }

    Map<String, String> headers = <String, String>{};

    if (requiresAuthentication || token != null) {
      if (authToken == null || authToken.isEmpty) {
        throw Exception('Please log in to continue');
      }

      headers['Authorization'] = 'Bearer $authToken';
    }

    try {
      Response<dynamic> response = await dio.post(
        '/$endpoint',
        data: body,
        options: Options(headers: headers),
      );

      debugPrint('API ENDPOINT: $endpoint');
      debugPrint('API STATUS: ${response.statusCode}');

      if (response.statusCode == 401 &&
          (requiresAuthentication || token != null)) {
        await handleSessionExpiry();

        throw Exception('Your session has expired. Please log in again.');
      }

      dynamic decodedBody = response.data;

      if (decodedBody is! Map<String, dynamic>) {
        throw Exception(
          'Invalid response received from server '
          '(HTTP ${response.statusCode}, ${decodedBody.runtimeType})',
        );
      }

      Map<String, dynamic> responseData = decodedBody;

      if (response.statusCode == null ||
          response.statusCode! < 200 ||
          response.statusCode! >= 300 ||
          responseData['success'] != true) {
        throw Exception(responseData['message'] ?? 'Request failed');
      }

      return responseData;
    } on DioException catch (error) {
      debugPrint('API ERROR: ${error.message}');
      debugPrint('API ERROR STATUS: ${error.response?.statusCode}');

      if (error.response?.data is Map<String, dynamic>) {
        Map<String, dynamic> errorData =
            error.response!.data as Map<String, dynamic>;

        throw Exception(errorData['message'] ?? 'Network request failed');
      }

      throw Exception(error.message ?? 'Unable to connect to the server');
    }
  }
}
