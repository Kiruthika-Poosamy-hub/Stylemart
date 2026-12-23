
// ignore_for_file: prefer_final_locals

import 'api_client.dart';

class AuthService {
  static Future<Map<String, dynamic>> generateOtp({
    required String mobileNumber,
    required String mode,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'generate_otp',
      body: <String, dynamic>{
        'mobileNumber': mobileNumber,
        'mode': mode,
      },
    );

    return responseData;
  }

  static Future<Map<String, dynamic>> verifyOtp({
    required String mobileNumber,
    required String otpCode,
    required String mode,
    String? userName,
  }) async {
    Map<String, dynamic> body = <String, dynamic>{
      'mobileNumber': mobileNumber,
      'otpCode': otpCode,
      'mode': mode,
    };

    if (userName != null && userName.trim().isNotEmpty) {
      body['userName'] = userName.trim();
    }

    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'verify_otp',
      body: body,
    );

    return responseData;
  }
}
